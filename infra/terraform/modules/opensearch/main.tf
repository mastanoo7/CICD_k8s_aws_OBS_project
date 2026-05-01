resource "aws_security_group" "os" {
  name        = "${var.name}-os-sg"
  description = "OpenSearch security group"
  vpc_id      = var.vpc_id

  ingress {
    description = "Allow HTTPS from VPC (tighten to app SGs)"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/8"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_kms_key" "os" {
  description             = "${var.name} OpenSearch encryption key"
  deletion_window_in_days = 30
  enable_key_rotation     = true
}

resource "aws_opensearch_domain" "this" {
  domain_name    = var.name
  engine_version = "OpenSearch_2.13"

  cluster_config {
    instance_type  = var.instance_type
    instance_count = var.instance_count
    zone_awareness_enabled = true
    zone_awareness_config {
      availability_zone_count = 3
    }
  }

  ebs_options {
    ebs_enabled = true
    volume_type = "gp3"
    volume_size = 200
  }

  vpc_options {
    subnet_ids         = slice(var.subnet_ids, 0, min(length(var.subnet_ids), 3))
    security_group_ids = [aws_security_group.os.id]
  }

  encrypt_at_rest {
    enabled    = true
    kms_key_id = aws_kms_key.os.arn
  }

  node_to_node_encryption {
    enabled = true
  }

  domain_endpoint_options {
    enforce_https       = true
    tls_security_policy = "Policy-Min-TLS-1-2-2019-07"
  }

  advanced_security_options {
    enabled                        = true
    internal_user_database_enabled = true

    master_user_options {
      master_user_name     = "admin"
      master_user_password = random_password.master.result
    }
  }

  logs_publishing_options {
    log_type                 = "INDEX_SLOW_LOGS"
    cloudwatch_log_group_arn = aws_cloudwatch_log_group.index_slow.arn
    enabled                  = true
  }

  logs_publishing_options {
    log_type                 = "SEARCH_SLOW_LOGS"
    cloudwatch_log_group_arn = aws_cloudwatch_log_group.search_slow.arn
    enabled                  = true
  }

  logs_publishing_options {
    log_type                 = "ES_APPLICATION_LOGS"
    cloudwatch_log_group_arn = aws_cloudwatch_log_group.app.arn
    enabled                  = true
  }
}

resource "random_password" "master" {
  length  = 32
  special = true
}

resource "aws_cloudwatch_log_group" "index_slow" {
  name              = "/aws/opensearch/${var.name}/index-slow"
  retention_in_days = 14
}

resource "aws_cloudwatch_log_group" "search_slow" {
  name              = "/aws/opensearch/${var.name}/search-slow"
  retention_in_days = 14
}

resource "aws_cloudwatch_log_group" "app" {
  name              = "/aws/opensearch/${var.name}/app"
  retention_in_days = 14
}

