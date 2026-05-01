provider "aws" {
  alias  = "region_a"
  region = var.region_a
}

provider "aws" {
  alias  = "region_b"
  region = var.region_b
}

resource "aws_dynamodb_table" "catalog" {
  provider         = aws.region_a
  name             = "${var.name}-catalog"
  billing_mode     = "PAY_PER_REQUEST"
  hash_key         = "pk"
  range_key        = "sk"
  stream_enabled   = true
  stream_view_type = "NEW_AND_OLD_IMAGES"

  attribute { name = "pk" type = "S" }
  attribute { name = "sk" type = "S" }

  point_in_time_recovery { enabled = true }

  replica {
    region_name = var.region_b
  }
}

resource "aws_dynamodb_table" "cart" {
  provider         = aws.region_a
  name             = "${var.name}-cart"
  billing_mode     = "PAY_PER_REQUEST"
  hash_key         = "pk"
  range_key        = "sk"
  stream_enabled   = true
  stream_view_type = "NEW_AND_OLD_IMAGES"

  attribute { name = "pk" type = "S" }
  attribute { name = "sk" type = "S" }

  ttl {
    attribute_name = "ttl"
    enabled        = true
  }

  point_in_time_recovery { enabled = true }

  replica {
    region_name = var.region_b
  }
}

