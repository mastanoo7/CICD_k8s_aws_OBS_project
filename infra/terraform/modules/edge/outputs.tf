output "static_bucket_name" {
  value = aws_s3_bucket.static.bucket
}

output "cloudfront_domain_name" {
  value = aws_cloudfront_distribution.static.domain_name
}

output "api_fqdn" {
  value = local.api_fqdn
}

