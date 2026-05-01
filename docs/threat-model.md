## 11) Security design (threat model highlights)

### Core principles

- **Least privilege** everywhere (IAM, Kubernetes RBAC, network policies).
- **Strong identity**: workload identity via IRSA (no static AWS keys in pods).
- **TLS everywhere**: edge + service-to-service (mTLS optional).
- **Secrets**: stored in AWS Secrets Manager, injected at runtime; rotated.
- **Defense in depth**: WAF, rate limiting, isolation, auditing.

### Trust boundaries

- **Public edge**: CloudFront + WAF
- **Ingress**: ALB/NLB into EKS
- **Service mesh boundary** (optional): if enabled, enforce mTLS + authZ policies
- **PCI boundary**: Payment service + its DB and secrets

### Key threats and mitigations

- **Credential leakage**
  - Mitigation: IRSA, no long-lived keys, secret scanning in CI, KMS encryption.
- **Injection (SQL/NoSQL)**
  - Mitigation: parameterized queries, input validation, WAF managed rules, SAST.
- **Supply chain**
  - Mitigation: dependency scanning, SBOM, image scanning, signed images (optional).
- **DDoS / bots**
  - Mitigation: WAF, CloudFront shielding, rate limiting at gateway, autoscaling.
- **Lateral movement**
  - Mitigation: namespace isolation, network policies, per-service IAM roles.

