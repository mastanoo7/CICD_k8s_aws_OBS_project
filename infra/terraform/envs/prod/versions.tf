terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.50"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = ">= 2.30"
    }
    helm = {
      source  = "hashicorp/helm"
      version = ">= 2.13"
    }
  }

  backend "s3" {
    # Configure in your environment (or via partial backend config):
    # bucket         = "my-tf-state-bucket"
    # key            = "ecom/prod/terraform.tfstate"
    # region         = "us-east-1"
    # dynamodb_table = "my-tf-locks"
    # encrypt        = true
  }
}

