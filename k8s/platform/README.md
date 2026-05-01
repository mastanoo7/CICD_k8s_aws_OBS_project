## Kubernetes platform layer

This folder defines cluster-level add-ons required by the platform:

- **Ingress**: `ingress-nginx` (internet-facing NLB)
- **cert-manager**: TLS certificate automation
- **external-dns**: Route53 DNS record automation (requires IRSA)
- **Argo Rollouts**: canary and blue/green deployments
- **metrics-server**: required for HPA
- **cluster-autoscaler**: node scaling (requires IAM permissions and/or IRSA)

### Install

Use the bootstrap script per cluster/region:

```powershell
./scripts/deploy/platform-bootstrap.ps1 -ClusterName ecom-prod-eks-a -Region us-east-1 -Env prod
./scripts/deploy/platform-bootstrap.ps1 -ClusterName ecom-prod-eks-b -Region eu-west-1 -Env prod
```

### Why Helm for platform add-ons

These projects evolve quickly and ship opinionated defaults. Helm keeps upgrades and rollback predictable, and values files here provide auditable configuration.

