## Observability stack

Included components:

- **Metrics**: `kube-prometheus-stack` (Prometheus + Alertmanager + Grafana)
- **Tracing**: Jaeger (OTLP enabled)
- **Alert rules**: baseline SLO burn-rate template

Install via:

```powershell
./scripts/deploy/observability-bootstrap.ps1 -ClusterName ecom-prod-eks-a -Region us-east-1
./scripts/deploy/observability-bootstrap.ps1 -ClusterName ecom-prod-eks-b -Region eu-west-1
```

