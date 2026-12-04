output "product_ids" {
  description = "Map of product slug to Paddle product ID (pro_...)."
  value       = { for slug, product in paddle_product.this : slug => product.id }
}

output "price_ids" {
  description = "Map of \"<product slug>.<price key>\" to Paddle price ID (pri_...). This is the map an app reads."
  value       = { for id, price in paddle_price.this : id => price.id }
}

output "products" {
  description = "Map of product slug to its Paddle product ID, status, and a map of price key to price ID."
  value = {
    for slug, product in paddle_product.this : slug => {
      id     = product.id
      status = product.status
      price_ids = {
        for id, price in paddle_price.this : local.prices[id].price_key => price.id
        if local.prices[id].product_slug == slug
      }
    }
  }
}
