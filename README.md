## Multi-region E-Commerce Platform (Production CI/CD + IaC)

This repository contains a **production-grade CI/CD + Infrastructure-as-Code** project for a highly scalable, multi-region, active-active e-commerce platform (Amazon-like).

### What’s inside

- **Architecture**: service boundaries, comms patterns, consistency model, failure handling, SLOs.
- **Terraform (AWS)**: multi-region VPC + EKS (2 regions), RDS (orders/payments), DynamoDB (catalog/cart), OpenSearch, S3+CloudFront, Route53 routing, WAF, IAM, Secrets.
- **Kubernetes platform layer**: ingress, cert-manager, external-dns, autoscaling, progressive delivery.
- **Helm charts**: one chart per service with required deployment strategies.
- **CI/CD** (GitHub Actions): build/test/security scans, image build/push to ECR, deploy dev→staging→prod (multi-region) with approvals.
- **Observability**: metrics (Prometheus/Grafana), logs (OpenSearch + Fluent Bit), tracing (Jaeger + OpenTelemetry), alerting + SLO templates.

### Folder structure

```text
.
├── .github/
│   └── workflows/
├── docs/
│   ├── architecture.md
│   ├── slos.md
│   ├── threat-model.md
│   └── runbooks/
├── infra/
│   └── terraform/
│       ├── envs/
│       │   ├── dev/
│       │   ├── staging/
│       │   └── prod/
│       └── modules/
├── k8s/
│   ├── platform/
│   └── namespaces/
├── charts/
│   ├── api-gateway/
│   ├── catalog/
│   ├── search/
│   ├── cart/
│   ├── payment/
│   └── order/
├── services/
│   ├── api-gateway/
│   ├── catalog/
│   ├── search/
│   ├── cart/
│   ├── payment/
│   └── order/
└── scripts/
    ├── ci/
    └── deploy/
```

### Regions

Default regions used throughout:

- **Primary**: `us-east-1`
- **Secondary**: `eu-west-1`

You can change these in Terraform variables and GitHub Actions secrets.

### Prerequisites

- AWS account + permissions to create EKS/VPC/RDS/OpenSearch/Route53/WAF/ECR/Secrets
- `terraform` \(>= 1.6\), `kubectl`, `helm`, `awscli`
- GitHub repo with environment protection rules (for staging/prod approvals)

### Docs

- **Architecture**: `docs/architecture.md`
- **SLOs & alerting**: `docs/slos.md`
- **Threat model**: `docs/threat-model.md`

---

## Remaining production configs to add (step-by-step)

This repo is a strong production-grade baseline, but a few **cloud + platform wiring items** are intentionally left for you to finalize later (so you can align them to your AWS account, domain, and security posture).

### A) TLS everywhere (ACM + cert-manager)

- **Goal**: HTTPS at CloudFront (static), HTTPS at API ingress, automated renewal.

**Step-by-step**

1. **Decide DNS + cert strategy**
   - CloudFront: ACM cert **must be in `us-east-1`**.
   - Regional ingress: either
     - use cert-manager (Let’s Encrypt) to issue certs in-cluster, or
     - use ACM certs per region and terminate TLS at ALB/NLB.

2. **Add ACM cert Terraform**
   - Create `infra/terraform/modules/acm/`:
     - `aws_acm_certificate` (DNS validation)
     - `aws_route53_record` validation records
     - `aws_acm_certificate_validation`
   - Update `infra/terraform/modules/edge/` to use:
     - `viewer_certificate { acm_certificate_arn = ... }` (instead of CloudFront default cert)

3. **Add cert-manager ClusterIssuer**
   - Add `k8s/platform/cert-manager/cluster-issuer-letsencrypt.yaml` with an ACME issuer.
   - Apply after installing cert-manager:

```bash
kubectl apply -f k8s/platform/cert-manager/cluster-issuer-letsencrypt.yaml
```

4. **Enable TLS on ingress**
   - Update `charts/api-gateway/values.yaml` (and any other public services) to include `ingress.tls` config.
   - Add TLS section in Helm `Ingress` template(s):
     - `cert-manager.io/cluster-issuer: letsencrypt-prod`
     - `spec.tls[].secretName`

---

### B) WAF (CloudFront + API ingress)

- **Goal**: bot/DDoS mitigation, OWASP managed rules, rate limiting.

**Step-by-step**

1. **Add Terraform WAF module**
   - Create `infra/terraform/modules/waf/`:
     - `aws_wafv2_web_acl` with AWS Managed Rule Groups (CommonRuleSet, SQLi, IP reputation)
     - optional `aws_wafv2_ip_set` for allow/deny lists

2. **Associate WAF**
   - CloudFront: associate WAF with CloudFront distribution in `modules/edge`.
   - ALB (if using ALB via AWS Load Balancer Controller): associate WAF to ALB ARN once created.

3. **Turn on `enable_waf`**
   - Use `var.enable_waf = true` in `infra/terraform/envs/*`.

---

### C) Route53 health checks for real multi-region failover

- **Goal**: automatic removal of unhealthy region endpoints (active-active with failover).

**Step-by-step**

1. **Expose real regional ingress endpoints**
   - After ingress is installed, capture the per-region LB DNS name:

```bash
kubectl -n ingress-nginx get svc ingress-nginx-controller -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'
```

2. **Feed endpoints into Terraform**
   - Add variables in `infra/terraform/envs/prod/variables.tf`:
     - `region_a_api_endpoint`
     - `region_b_api_endpoint`
   - Pass those to `module.edge` instead of `module.eks_region_*.ingress_placeholder_dns`.

3. **Add Route53 health checks**
   - Create `infra/terraform/modules/route53-healthchecks/`:
     - `aws_route53_health_check` for each regional endpoint (HTTPS check on `/healthz`)
   - Update `aws_route53_record` latency records to attach health checks.

---

### D) IRSA (IAM Roles for Service Accounts) for platform controllers

- **Goal**: no static AWS keys in pods; least-privilege workload identity.

**Step-by-step**

1. **Create a Terraform IRSA module**
   - Create `infra/terraform/modules/irsa/`:
     - inputs: `oidc_provider_arn`, `oidc_issuer_url`, `namespace`, `service_account_name`
     - outputs: role ARN
     - create IAM role with trust policy for the service account

2. **Wire IRSA for these add-ons**
   - **external-dns**: allow `route53:ChangeResourceRecordSets` + `route53:ListHostedZones*`
   - **aws-load-balancer-controller**: use AWS recommended policy
   - **cluster-autoscaler**: allow ASG scaling actions
   - **fluent-bit** (if sending to OpenSearch/CloudWatch): allow `es:ESHttp*` or `logs:*` depending on sink

3. **Update Helm values**
   - Replace `REPLACE_WITH_IRSA_ROLE_ARN` in:
     - `k8s/platform/aws-load-balancer-controller/values-aws-load-balancer-controller.yaml`
     - cluster-autoscaler install in `scripts/deploy/platform-bootstrap.ps1`
   - For `external-dns`, set serviceAccount annotations similarly.

---

### E) Kafka/MSK (event streaming) — multi-region design

- **Goal**: async integration, spike absorption, eventual consistency for catalog/search.

**Step-by-step**

1. **Provision MSK in both regions**
   - `infra/terraform/modules/msk` exists and is wired for Region A in prod.
   - Add Region B MSK by creating `module "msk_region_b"` in `infra/terraform/envs/prod/main.tf` using the `aws.region_b` provider.

2. **Pick a replication strategy**
   - **Option 1 (recommended)**: per-region topics + replicate with MirrorMaker2 (operationally heavy but standard)
   - **Option 2**: single-region MSK + cross-region producers/consumers (simpler, higher latency, less resilient)

3. **Define topic conventions**
   - `catalog.events`, `order.events`, `payment.events` (partition keys based on entity ID for ordering)

---

### F) Observability completeness (metrics + logs + tracing)

- **Goal**: Prometheus/Grafana, centralized logs, tracing, actionable alerts.

**Step-by-step**

1. **Prometheus scraping**
   - Add ServiceMonitors (if using kube-prometheus-stack CRDs) for each service on `/metrics`.
   - Or add annotations `prometheus.io/scrape: "true"` + `prometheus.io/port`.

2. **Logging sink**
   - Fluent Bit values are wired for OpenSearch output in `k8s/platform/logging/values-fluent-bit.yaml`.
   - Provide:
     - `OPENSEARCH_HOST`, `OPENSEARCH_PORT=443`, `OPENSEARCH_INDEX`, `AWS_REGION`
     - IRSA permissions for SigV4 OpenSearch access.

3. **Tracing**
   - Services export OTLP to Jaeger (`OTEL_EXPORTER_OTLP_ENDPOINT`).
   - For production, consider adding an **OpenTelemetry Collector** as a fan-in and sampler.

4. **Alerts and SLOs**
   - Start with `k8s/platform/observability/alerts/slo-burnrate.yaml`.
   - Add per-service latency + saturation alerts and error-budget burn rate windows (1h/6h/3d).

---

### G) CI/CD hardening (final production pipeline)

- **Goal**: reproducible releases, validated charts, real integration tests, safe promotions.

**Step-by-step**

1. **Helm validation**
   - Add steps to `.github/workflows/cicd.yaml`:
     - `helm lint charts/<svc>`
     - `helm template` render checks per env

2. **Integration tests**
   - Replace the placeholder job with:
     - k6 smoke tests (gateway + key service endpoints)
     - contract tests between gateway and services (optional)

3. **Environment config**
   - Move hardcoded hosts (`dev-api.example.com`, etc.) into env-specific values files:
     - `charts/<svc>/values-dev.yaml`
     - `charts/<svc>/values-staging.yaml`
     - `charts/<svc>/values-prod.yaml`

4. **Approvals**
   - Enforce manual approvals using GitHub **Environments** protection rules for `production`.

