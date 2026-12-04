output "price_ids" {
  description = "Map of product.price key to Paddle price ID."
  value       = module.catalog.price_ids
}
