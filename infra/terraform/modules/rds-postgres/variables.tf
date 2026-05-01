variable "name" {
  type        = string
  description = "DB identifier/name prefix."
}

variable "aws_region" {
  type        = string
  description = "Region (informational)."
}

variable "vpc_id" {
  type        = string
  description = "VPC for security groups."
}

variable "subnet_ids" {
  type        = list(string)
  description = "Private subnets for DB subnet group."
}

variable "engine_version" {
  type        = string
  default     = "16.3"
  description = "Postgres engine version."
}

variable "instance_class" {
  type        = string
  default     = "db.r6g.large"
  description = "RDS instance class."
}

variable "allocated_storage_gb" {
  type        = number
  default     = 200
}

variable "max_allocated_storage_gb" {
  type        = number
  default     = 1000
}

variable "multi_az" {
  type        = bool
  default     = true
}

