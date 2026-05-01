variable "project" {
  type        = string
  default     = "ecom"
}

variable "environment" {
  type        = string
  default     = "dev"
}

variable "region_a" {
  type        = string
  default     = "us-east-1"
}

variable "region_b" {
  type        = string
  default     = "eu-west-1"
}

variable "default_tags" {
  type        = map(string)
  default = {
    "app"        = "ecom"
    "managed-by" = "terraform"
    "env"        = "dev"
  }
}

variable "domain_name" {
  type        = string
  description = "Root domain (optional in dev)."
  default     = ""
}

variable "hosted_zone_id" {
  type        = string
  default     = ""
}

