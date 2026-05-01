variable "repo_prefix" {
  type        = string
  description = "ECR repository prefix (namespace)."
  default     = "ecom"
}

variable "repositories" {
  type        = list(string)
  description = "Repository names (service names)."
}

