variable "name" {
  type        = string
  description = "Replication group id / name."
}

variable "vpc_id" {
  type        = string
  description = "VPC ID."
}

variable "subnet_ids" {
  type        = list(string)
  description = "Private subnet IDs."
}

variable "node_type" {
  type        = string
  default     = "cache.r7g.large"
}

