provider "aws" {
  region = var.region_a
  default_tags {
    tags = var.default_tags
  }
}

provider "aws" {
  alias  = "region_b"
  region = var.region_b
  default_tags {
    tags = var.default_tags
  }
}

# Kubernetes/Helm providers are configured after EKS creation via data sources.
