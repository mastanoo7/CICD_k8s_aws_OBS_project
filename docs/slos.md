## 10) Observability: SLIs/SLOs, error budgets, alerting

### Service tiers

- **Tier 0 (money movement)**: Payment
- **Tier 1 (revenue-critical)**: API Gateway, Order
- **Tier 2 (experience-critical)**: Catalog, Cart, Search

### Golden signals (SLIs)

- **Availability**: successful requests / total requests (by endpoint)
- **Latency**: p50/p90/p99 (by endpoint)
- **Traffic**: RPS/QPS, queue throughput
- **Errors**: 4xx/5xx rates, dependency errors, timeouts
- **Saturation**: CPU/memory, thread pools, connection pools, queue lag, DB CPU/IOPS

### Example SLOs (starting point; tune with real data)

- **API Gateway**
  - Availability: **99.95%** monthly
  - Latency: **p99 < 300ms** for `GET` endpoints (excluding downstream)

- **Catalog**
  - Availability: **99.9%**
  - Latency: **p99 < 250ms** for `GET /products/{id}`

- **Search**
  - Availability: **99.9%**
  - Latency: **p99 < 500ms** for query endpoints

- **Cart**
  - Availability: **99.9%**
  - Latency: **p99 < 250ms**

- **Order**
  - Availability: **99.95%**
  - Latency: **p99 < 400ms**

- **Payment**
  - Availability: **99.99%**
  - Latency: **p99 < 500ms** for authorize/capture (excluding external PSP)
  - Correctness SLI: **0** double-captures; idempotency collisions < 1e-6

### Error budgets

For a 30-day month:

- **99.9%** → ~43.2 minutes
- **99.95%** → ~21.6 minutes
- **99.99%** → ~4.32 minutes

Budget policies:

- If burn rate exceeds thresholds, **freeze risky releases** (feature work) and focus on reliability.

### Alerting (multi-window burn-rate)

Use alerting on **burn rate** rather than raw error rates to reduce noise.

Examples:

- **Page**: 2% budget burn in 1h AND 5% in 6h
- **Ticket**: 2% in 6h AND 5% in 3d

This repo ships Prometheus alert rule templates under `k8s/platform/observability/alerts/`.

