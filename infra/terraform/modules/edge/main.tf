locals {
  api_fqdn = "api.${var.domain_name}"
}

# Static content bucket + CloudFront are included for completeness; wire your frontend build to this origin.
resource "aws_s3_bucket" "static" {
  bucket        = "${var.name}-static"
  force_destroy = false
}

resource "aws_s3_bucket_versioning" "static" {
  bucket = aws_s3_bucket.static.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_public_access_block" "static" {
  bucket                  = aws_s3_bucket.static.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_cloudfront_origin_access_control" "oac" {
  name                              = "${var.name}-oac"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

resource "aws_cloudfront_distribution" "static" {
  enabled             = true
  default_root_object = "index.html"

  origin {
    domain_name              = aws_s3_bucket.static.bucket_regional_domain_name
    origin_id                = "s3-static"
    origin_access_control_id = aws_cloudfront_origin_access_control.oac.id
  }

  default_cache_behavior {
    target_origin_id       = "s3-static"
    viewer_protocol_policy = "redirect-to-https"
    allowed_methods        = ["GET", "HEAD", "OPTIONS"]
    cached_methods         = ["GET", "HEAD", "OPTIONS"]

    forwarded_values {
      query_string = false
      cookies { forward = "none" }
    }
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    cloudfront_default_certificate = true
  }
}

# API routing: Route53 latency-based DNS to per-region ingress endpoints.
# In production, prefer AWS Global Accelerator for faster failover and stable IPs; this module keeps it DNS-only by default.
resource "aws_route53_record" "api_region_a" {
  zone_id = var.hosted_zone_id
  name    = local.api_fqdn
  type    = "CNAME"
  ttl     = 30
  records = [var.region_a_endpoint]

  set_identifier = "region-a"
  latency_routing_policy {
    region = "us-east-1"
  }
}

resource "aws_route53_record" "api_region_b" {
  zone_id = var.hosted_zone_id
  name    = local.api_fqdn
  type    = "CNAME"
  ttl     = 30
  records = [var.region_b_endpoint]

  set_identifier = "region-b"
  latency_routing_policy {
    region = "eu-west-1"
  }
}

