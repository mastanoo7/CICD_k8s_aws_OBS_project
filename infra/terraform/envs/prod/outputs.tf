output "region_a" {
  value = var.region_a
}

output "region_b" {
  value = var.region_b
}

output "eks_region_a_cluster_name" {
  value = module.eks_region_a.cluster_name
}

output "eks_region_b_cluster_name" {
  value = module.eks_region_b.cluster_name
}

