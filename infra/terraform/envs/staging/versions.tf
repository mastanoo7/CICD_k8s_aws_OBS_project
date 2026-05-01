terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.50"
    }
  }

  backend "s3" {
    # bucket         = "my-tf-state-bucket"
    # key            = "ecom/staging/terraform.tfstate"
    # region         = "us-east-1"
    # dynamodb_table = "my-tf-locks"
    # encrypt        = true
  }
}

