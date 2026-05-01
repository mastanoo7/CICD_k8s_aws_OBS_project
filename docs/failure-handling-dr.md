## 8) Failure handling and 9) Disaster Recovery

### Region failure (active-active)

- **Routing**: Route53 latency records per region with health checks; unhealthy region is removed from rotation.
- **Stateless services**: safe to restart in the surviving region; HPA + cluster autoscaler absorb the surge.
- **Catalog/Cart**: DynamoDB Global Tables continue serving reads/writes in the surviving region; conflicts resolved by DynamoDB.
- **Search**: OpenSearch continues in surviving region; indexing resumes from Kafka consumers.
- **Orders/Payments**:
  - Writes are **strongly consistent within a region**.
  - Cross-region replication is async; during region loss you either:
    - **Failover mode**: promote standby and accept potential minimal data loss (bounded by replication lag), or
    - **Degraded mode**: pause new payment captures until authoritative region restored (depends on business/RPO policy).

### Payment service failure (correctness first)

- **Circuit breaker** on outbound calls to PSPs and DB, fail fast.
- **Retries** only for safe, idempotent operations (must use idempotency keys).
- **Idempotency**: every payment intent + capture request carries idempotency key persisted transactionally.
- **Timeout budgets**: keep tight to prevent queue buildup and cascading failures.

### Queue-based decoupling

- Use Kafka topics for domain events:
  - `catalog.events` → consumed by search indexer
  - `payment.events` → consumed by order state transitions
  - `order.events` → consumed by fulfillment/notifications
- Backpressure: consumers scale by lag; producers never block synchronous request paths longer than SLA.

---

## DR targets

- **RTO < 5 minutes**: traffic cutover (Route53/GA), cluster scale-up, critical services ready.
- **RPO near zero for payments**:
  - Achieve near-zero by designing payments as a **single-writer** domain and using durable transactional storage.
  - For true near-zero across regions, use a globally consistent database (e.g., Spanner-like) or accept a single active region for payments with hot standby.

### Backups

- **RDS**: automated backups + PITR, cross-region snapshot copy.
- **DynamoDB**: PITR + on-demand backups.
- **OpenSearch**: snapshots to S3.

