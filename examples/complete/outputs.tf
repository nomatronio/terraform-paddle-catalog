output "product_ids" {
  description = "Map of product slug to Paddle product ID."
  value       = module.catalog.product_ids
}

output "price_ids" {
  description = "Map of product.price key to Paddle price ID."
  value       = module.catalog.price_ids
}

output "price_ids_json" {
  description = "The same price ID map as JSON, for an app that reads one environment variable."
  value       = jsonencode(module.catalog.price_ids)
}
