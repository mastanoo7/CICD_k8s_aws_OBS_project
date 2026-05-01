variable "name" {
  type        = string
  description = "EKS cluster name."
}

variable "aws_region" {
  type        = string
  description = "Region (informational)."
}

variable "vpc_id" {
  type        = string
  description = "VPC ID."
}

variable "private_subnet_ids" {
  type        = list(string)
  description = "Private subnets for nodes/control plane."
}

variable "public_subnet_ids" {
  type        = list(string)
  description = "Public subnets (for load balancers)."
}

variable "kubernetes_version" {
  type        = string
  description = "EKS Kubernetes version."
  default     = "1.30"
}

variable "node_instance_types" {
  type        = list(string)
  description = "Managed node group instance types."
  default     = ["m6i.xlarge"]
}

variable "node_desired_size" {
  type        = number
  default     = 3
}

variable "node_min_size" {
  type        = number
  default     = 3
}

variable "node_max_size" {
  type        = number
  default     = 30
}

