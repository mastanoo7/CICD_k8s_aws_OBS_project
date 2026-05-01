## Terraform (AWS) — Multi-region active-active

### Layout

- `envs/dev`, `envs/staging`, `envs/prod`: environment roots
- `modules/*`: reusable modules (network, eks, rds, dynamodb, opensearch, edge, observability wiring)

### Remote state (recommended)

Use an S3 backend with DynamoDB state locking per environment.

This repo includes a backend stanza in each environment; you must set:

- bucket name
- dynamodb lock table
- kms key (optional but recommended)

### Regions

Default:

- `us-east-1` (region_a)
- `eu-west-1` (region_b)

### Apply order

1. Bootstrap remote state (S3 + DynamoDB) **once** per AWS account
2. `terraform init`
3. `terraform apply` for `envs/dev`, then `staging`, then `prod`

