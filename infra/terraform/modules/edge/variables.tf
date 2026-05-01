variable "name" {
  type        = string
  description = "Edge stack name."
}

variable "domain_name" {
  type        = string
  description = "Root domain name."
}

variable "hosted_zone_id" {
  type        = string
  description = "Route53 hosted zone ID."
}

variable "enable_waf" {
  type        = bool
  default     = true
}

variable "region_a_endpoint" {
  type        = string
  description = "Region A ingress endpoint (ALB DNS or GA)."
}

variable "region_b_endpoint" {
  type        = string
  description = "Region B ingress endpoint (ALB DNS or GA)."
}

