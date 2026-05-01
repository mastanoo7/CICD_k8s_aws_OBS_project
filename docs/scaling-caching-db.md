## 4) Scaling, 5) Database, 6) Caching, 7) Sessions

### Scaling strategy

- **HPA**: CPU + custom metrics (RPS, p95 latency) per service.
- **Cluster Autoscaler**: adds/removes nodes based on unschedulable pods.
- **Event-driven scaling**:
  - Scale Kafka consumers based on **consumer lag** (KEDA recommended).
  - Scale async workers based on queue depth (SQS) where used.
- **CDN**: CloudFront caches static assets and cacheable GETs.
- **Redis**: offloads hot reads (cart, catalog fragments, auth).

### Database design

#### Payments / Orders (RDS Postgres)

- **Multi-AZ** for HA in-region.
- **Read replicas** for read scaling (order history, admin queries).
- **Strong consistency**: all payment writes are transactional; use SERIALIZABLE selectively and strict row-level locks only where needed.
- **Sharding** (if needed):
  - Start with partitioning by `tenant_id`/`merchant_id` or `user_id` for high scale.
  - Introduce application-level sharding only after exhausting vertical + read replica scaling.

#### Catalog / Cart (DynamoDB)

- **Partition keys**:
  - `catalog`: `pk = "PRODUCT#<id>"`, `sk = "META"` + GSIs for category/brand searches.
  - `cart`: `pk = "USER#<id>"`, `sk = "CART#<cartId>"` with TTL for abandoned carts.
- **Multi-region**: DynamoDB Global Tables provide active-active replication.
- **Hot partitions**: mitigate by adding entropy (e.g., `PRODUCT#<id>#<bucket>`) for extremely hot keys.

#### Search (OpenSearch)

- Per-region domains; index updates are async.
- Tune shards/replicas per index; isolate heavy query workloads via dedicated nodes.

### Caching strategy

- **Redis cluster**:
  - Cache-aside pattern for product details, cart summaries.
  - TTLs: short for volatile pricing/promotions; longer for static product metadata.
- **Invalidation**:
  - Catalog updates emit `ProductUpdated` event → consumers invalidate relevant Redis keys.
  - Prefer **versioned cache keys** (e.g., `product:<id>:v<version>`) to avoid thundering invalidations.

### Session management

- Services are **stateless**.
- **JWT** for auth (short-lived access tokens + refresh tokens).
- If sessions are needed (e.g., device trust), store in Redis with TTL.

