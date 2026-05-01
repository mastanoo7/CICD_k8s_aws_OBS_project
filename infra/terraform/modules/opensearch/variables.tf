variable "name" {
  type        = string
  description = "OpenSearch domain name."
}

variable "aws_region" {
  type        = string
  description = "Region (informational)."
}

variable "vpc_id" {
  type        = string
  description = "VPC ID."
}

variable "subnet_ids" {
  type        = list(string)
  description = "Private subnet IDs."
}

variable "instance_type" {
  type        = string
  description = "OpenSearch instance type."
  default     = "m6g.large.search"
}

variable "instance_count" {
  type        = number
  default     = 3
}

