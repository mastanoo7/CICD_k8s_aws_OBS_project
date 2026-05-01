locals {
  name = "${var.project}-${var.environment}"
}

module "network_region_a" {
  source      = "../../modules/network"
  name        = "${local.name}-a"
  aws_region  = var.region_a
  cidr_block  = "10.110.0.0/16"
  az_count    = 2
}

module "network_region_b" {
  providers  = { aws = aws.region_b }
  source     = "../../modules/network"
  name       = "${local.name}-b"
  aws_region = var.region_b
  cidr_block = "10.120.0.0/16"
  az_count   = 2
}

module "eks_region_a" {
  source      = "../../modules/eks"
  name        = "${local.name}-eks-a"
  aws_region  = var.region_a
  vpc_id      = module.network_region_a.vpc_id
  private_subnet_ids = module.network_region_a.private_subnet_ids
  public_subnet_ids  = module.network_region_a.public_subnet_ids

  node_instance_types = ["m6i.large"]
  node_desired_size   = 2
  node_min_size       = 2
  node_max_size       = 10
}

module "eks_region_b" {
  providers  = { aws = aws.region_b }
  source     = "../../modules/eks"
  name       = "${local.name}-eks-b"
  aws_region = var.region_b
  vpc_id      = module.network_region_b.vpc_id
  private_subnet_ids = module.network_region_b.private_subnet_ids
  public_subnet_ids  = module.network_region_b.public_subnet_ids

  node_instance_types = ["m6i.large"]
  node_desired_size   = 2
  node_min_size       = 2
  node_max_size       = 10
}

module "dynamodb_global" {
  source   = "../../modules/dynamodb-global"
  name     = "${local.name}"
  region_a = var.region_a
  region_b = var.region_b
}

