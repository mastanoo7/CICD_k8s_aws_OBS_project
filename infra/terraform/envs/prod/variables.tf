variable "project" {
  type        = string
  description = "Project name prefix."
  default     = "ecom"
}

variable "environment" {
  type        = string
  description = "Environment name."
  default     = "prod"
}

variable "region_a" {
  type        = string
  description = "Primary region."
  default     = "us-east-1"
}

variable "region_b" {
  type        = string
  description = "Secondary region."
  default     = "eu-west-1"
}

variable "default_tags" {
  type        = map(string)
  description = "Default AWS tags applied to all resources."
  default = {
    "app"        = "ecom"
    "managed-by" = "terraform"
  }
}

variable "domain_name" {
  type        = string
  description = "Public root domain for the platform (Route53 hosted zone must exist)."
}

variable "hosted_zone_id" {
  type        = string
  description = "Route53 Hosted Zone ID for domain_name."
}

variable "enable_waf" {
  type        = bool
  description = "Enable WAF on CloudFront/ALB."
  default     = true
}

