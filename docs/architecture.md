## 1) Architecture Design (Multi-region, Active-Active)

### Goals and constraints mapped to design

- **10M+ daily users + 10x spikes**: horizontal scaling everywhere (stateless services), queue buffering, aggressive caching, CDN offload, autoscaling at pod + node layers.
- **Microservices**: bounded contexts, independent deployability, per-service data ownership.
- **Multi-region active-active**: Route53 latency/geo routing to both regions, identical stacks, event streams replicated, read-local where possible.
- **Zero downtime**: progressive delivery (blue/green, canary, rolling), strict readiness/liveness, PDBs, HPA, graceful termination.
- **Strong consistency for payments**: transactional RDBMS + strict write path and idempotency; avoid cross-region synchronous commits.
- **Eventual consistency for catalog/search**: event-driven replication and index updates.
- **High observability and fault isolation**: golden signals, distributed tracing, per-service SLOs, blast-radius controls (namespaces, quotas, circuit breakers).

---

### Microservices and responsibilities

- **API Gateway Service**
  - **Responsibility**: north-south edge API aggregation, authn/z, rate limiting hooks, request routing to internal services, tenant-aware routing, response shaping.
  - **Protocols**: REST to clients; internal REST/gRPC to services (prefer gRPC for high-QPS service-to-service).

- **Product Catalog Service**
  - **Responsibility**: product CRUD, pricing metadata (not payment), inventory snapshot (authoritative inventory may be separate), product attributes.
  - **Consistency**: eventual across regions; source of truth per partition/key.
  - **Storage**: DynamoDB (high scale, flexible schema, global tables).

- **Search Service (OpenSearch)**
  - **Responsibility**: search queries, faceting, ranking signals, index management endpoints (internal).
  - **Consistency**: eventual; indexing driven by events from catalog.
  - **Storage**: OpenSearch domain per region, async replication of index ops.

- **Cart Service**
  - **Responsibility**: cart sessions/items, promotions snapshot, cart price estimation, cart merges.
  - **Consistency**: eventual; reconcile at checkout.
  - **Storage**: DynamoDB + Redis cache for hot carts.

- **Order Management Service**
  - **Responsibility**: order lifecycle (created/confirmed/shipped), orchestration, emits order events.
  - **Consistency**: strong in-region for writes; cross-region via replication and eventing.
  - **Storage**: RDS (PostgreSQL) with read replicas.

- **Payment Service**
  - **Responsibility**: payment authorization/capture/refund, idempotency, ledger events, PCI boundary enforcement, calls external payment processors.
  - **Consistency**: strong; single-writer per payment intent; strict idempotency keys.
  - **Storage**: RDS (PostgreSQL) with synchronous durability; multi-AZ.

---

### Communication patterns (why)

- **Client → API Gateway**: REST/HTTP + TLS
  - **Why**: broad compatibility for web/mobile and caching behavior at edge.

- **Gateway → services**: gRPC for high-QPS internal calls; REST where needed
  - **Why**: efficient binary protocol, strict IDL, better p99 latency and backpressure.

- **Async events (Kafka/MSK)** between services:
  - **Catalog → Search**: `ProductUpdated` events → indexer consumes → OpenSearch updates.
  - **Order → downstream**: `OrderCreated`, `OrderPaid`, etc.
  - **Why**: decouples workloads, absorbs spikes, enables eventual consistency cleanly.

- **Payment write path**:
  - **Synchronous** within a region: Order → Payment (gRPC) for auth/capture.
  - **Async** for downstream side effects: Payment emits `PaymentCaptured` event.
  - **Why**: strong consistency and correctness for money movement, but side effects remain decoupled.

---

### Infrastructure components (AWS, multi-region)

Per region (`us-east-1`, `eu-west-1`):

- **Edge**: CloudFront + WAF
- **Static content**: S3 (origin) + CloudFront distribution
- **Ingress**: AWS Load Balancer Controller (ALB/NLB)
- **Kubernetes**: EKS cluster (multi-AZ nodegroups)
- **Messaging**: MSK (Kafka) or Amazon MQ/SQS where appropriate (this repo uses MSK for event streams)
- **Databases**
  - **RDS PostgreSQL** for `payment` and `order` (Multi-AZ, read replicas)
  - **DynamoDB** for `catalog` and `cart` (Global Tables)
  - **OpenSearch** for `search` (domain per region)
- **Cache**: ElastiCache Redis (cluster mode enabled)
- **Secrets**: Secrets Manager + IRSA (Kubernetes service accounts → IAM roles)
- **Routing/failover**: Route53 latency-based routing with health checks

---

### Active-active routing (normal + failover)

- **Normal**: Route53 latency-based routing sends users to closest healthy region.
- **Region failure**: Route53 health checks remove unhealthy region endpoints; traffic shifts automatically.
- **Data**:
  - **DynamoDB Global Tables**: multi-region active-active for catalog/cart.
  - **RDS**: strong consistency enforced *within* a region for payments/orders; cross-region is via read replicas/async replication + promoted failover (see DR section).

---

### Zero downtime deployment strategies

- **Payment**: **Blue-Green**
  - **Why**: minimizes risk for strongly consistent, stateful workflows; enables instant rollback.
- **Catalog + Search**: **Canary**
  - **Why**: gradual exposure reduces risk for high read traffic paths and index behavior changes.
- **Cart + Order + Gateway**: **Rolling update**
  - **Why**: stateless + backward-compatible APIs; simplest safe strategy.

Progressive delivery is implemented with **Argo Rollouts** (blue/green + canary) and native Deployments for rolling updates.

---

## ASCII Architecture Diagram (High-level)

```text
                   +--------------------+
     Users         |   Route53 (LBR)    |
  (Web/Mobile) --->| latency + health   |
                   +---------+----------+
                             |
               +-------------+-------------+
               |                           |
        +------+-------+            +------+-------+
        | Region A     |            | Region B     |
        | us-east-1    |            | eu-west-1    |
        +------+-------+            +------+-------+
               |                           |
     +---------v----------+      +---------v----------+
     | CloudFront + WAF   |      | CloudFront + WAF   |
     +---------+----------+      +---------+----------+
               |                           |
     +---------v----------+      +---------v----------+
     | ALB/NLB Ingress    |      | ALB/NLB Ingress    |
     +---------+----------+      +---------+----------+
               |                           |
        +------v-------------------------------v------+
        |                 EKS Cluster                |
        |  API Gateway  Catalog  Cart  Order Payment |
        +---+-----+--------+------+-----+------+-----+
            |     |        |      |     |      |
            |     |        |      |     |      +--> RDS Postgres (Payment) (Multi-AZ)
            |     |        |      |     +---------> RDS Postgres (Orders)  (Multi-AZ + RR)
            |     |        |      +---------------> Kafka/MSK (events)
            |     |        +----------------------> DynamoDB Global Tables (Catalog/Cart)
            |     +-------------------------------> OpenSearch Domain (Search)
            +-------------------------------------> Redis (ElastiCache)

   Observability (per region): Prometheus/Grafana + Jaeger + FluentBit -> OpenSearch
```

