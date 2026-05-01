variable "name" {
  type        = string
  description = "MSK cluster name."
}

variable "vpc_id" {
  type        = string
  description = "VPC ID."
}

variable "subnet_ids" {
  type        = list(string)
  description = "Private subnet IDs."
}

variable "kafka_version" {
  type        = string
  default     = "3.6.0"
}

variable "broker_instance_type" {
  type        = string
  default     = "kafka.m7g.large"
}

variable "ebs_volume_size" {
  type        = number
  default     = 500
}

