## Edge module

Includes:

- S3 + CloudFront for static content
- Route53 latency-based DNS records for `api.<domain>`

Notes:

- **Recommended**: Use **AWS Global Accelerator** for faster, more deterministic regional failover and static anycast IPs. This module keeps DNS-only routing for portability and simplicity.
- Wire `region_a_endpoint` and `region_b_endpoint` to the per-region ALB/NLB DNS names created by the Kubernetes ingress layer.

