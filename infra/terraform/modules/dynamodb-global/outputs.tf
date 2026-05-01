output "catalog_table_name" {
  value = aws_dynamodb_table.catalog.name
}

output "cart_table_name" {
  value = aws_dynamodb_table.cart.name
}

