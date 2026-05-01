variable "name" {
  type        = string
  description = "Name prefix for network resources."
}

variable "aws_region" {
  type        = string
  description = "Region for informational tagging."
}

variable "cidr_block" {
  type        = string
  description = "VPC CIDR block."
}

variable "az_count" {
  type        = number
  description = "Number of AZs to use."
  default     = 3
}

