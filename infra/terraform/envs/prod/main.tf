locals {
  name = "${var.project}-${var.environment}"
}

module "network_region_a" {
  source      = "../../modules/network"
  name        = "${local.name}-a"
  aws_region  = var.region_a
  cidr_block  = "10.10.0.0/16"
  az_count    = 3
}

module "network_region_b" {
  providers = { aws = aws.region_b }
  source    = "../../modules/network"
  name      = "${local.name}-b"
  aws_region = var.region_b
  cidr_block = "10.20.0.0/16"
  az_count   = 3
}

module "eks_region_a" {
  source      = "../../modules/eks"
  name        = "${local.name}-eks-a"
  aws_region  = var.region_a
  vpc_id      = module.network_region_a.vpc_id
  private_subnet_ids = module.network_region_a.private_subnet_ids
  public_subnet_ids  = module.network_region_a.public_subnet_ids
}

module "eks_region_b" {
  providers = { aws = aws.region_b }
  source    = "../../modules/eks"
  name      = "${local.name}-eks-b"
  aws_region = var.region_b
  vpc_id      = module.network_region_b.vpc_id
  private_subnet_ids = module.network_region_b.private_subnet_ids
  public_subnet_ids  = module.network_region_b.public_subnet_ids
}

# Data plane (payments/orders strong consistency in-region; DR handled separately)
module "rds_orders_region_a" {
  source     = "../../modules/rds-postgres"
  name       = "${local.name}-orders-a"
  aws_region = var.region_a
  vpc_id     = module.network_region_a.vpc_id
  subnet_ids = module.network_region_a.private_subnet_ids
}

module "rds_payments_region_a" {
  source     = "../../modules/rds-postgres"
  name       = "${local.name}-payments-a"
  aws_region = var.region_a
  vpc_id     = module.network_region_a.vpc_id
  subnet_ids = module.network_region_a.private_subnet_ids
}

module "rds_orders_region_b" {
  providers  = { aws = aws.region_b }
  source     = "../../modules/rds-postgres"
  name       = "${local.name}-orders-b"
  aws_region = var.region_b
  vpc_id     = module.network_region_b.vpc_id
  subnet_ids = module.network_region_b.private_subnet_ids
}

module "rds_payments_region_b" {
  providers  = { aws = aws.region_b }
  source     = "../../modules/rds-postgres"
  name       = "${local.name}-payments-b"
  aws_region = var.region_b
  vpc_id     = module.network_region_b.vpc_id
  subnet_ids = module.network_region_b.private_subnet_ids
}

module "dynamodb_global" {
  source      = "../../modules/dynamodb-global"
  name        = "${local.name}"
  region_a    = var.region_a
  region_b    = var.region_b
}

module "opensearch_region_a" {
  source     = "../../modules/opensearch"
  name       = "${local.name}-search-a"
  aws_region = var.region_a
  vpc_id     = module.network_region_a.vpc_id
  subnet_ids = module.network_region_a.private_subnet_ids
}

module "opensearch_region_b" {
  providers  = { aws = aws.region_b }
  source     = "../../modules/opensearch"
  name       = "${local.name}-search-b"
  aws_region = var.region_b
  vpc_id     = module.network_region_b.vpc_id
  subnet_ids = module.network_region_b.private_subnet_ids
}

module "ecr_region_a" {
  source       = "../../modules/ecr"
  repo_prefix  = var.project
  repositories = ["api-gateway", "catalog", "cart", "order", "payment", "search"]
}

module "redis_region_a" {
  source    = "../../modules/redis"
  name      = "${local.name}-redis-a"
  vpc_id    = module.network_region_a.vpc_id
  subnet_ids = module.network_region_a.private_subnet_ids
}

module "redis_region_b" {
  providers = { aws = aws.region_b }
  source    = "../../modules/redis"
  name      = "${local.name}-redis-b"
  vpc_id    = module.network_region_b.vpc_id
  subnet_ids = module.network_region_b.private_subnet_ids
}

module "msk_region_a" {
  source    = "../../modules/msk"
  name      = "${local.name}-msk-a"
  vpc_id    = module.network_region_a.vpc_id
  subnet_ids = module.network_region_a.private_subnet_ids
}

module "edge" {
  source         = "../../modules/edge"
  name           = local.name
  domain_name    = var.domain_name
  hosted_zone_id = var.hosted_zone_id
  enable_waf     = var.enable_waf

  # Region endpoints (ALB DNS names or Global Accelerator) get wired here.
  # These are exposed after platform ingress is created.
  region_a_endpoint = module.eks_region_a.ingress_placeholder_dns
  region_b_endpoint = module.eks_region_b.ingress_placeholder_dns
}

