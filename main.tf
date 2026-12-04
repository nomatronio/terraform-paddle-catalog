locals {
  # One entry per price, keyed "<product slug>.<price key>". The key is the
  # Terraform identity of the price, so reordering or removing other entries
  # never recreates it.
  prices = merge([
    for slug, product in var.products : {
      for key, price in product.prices : "${slug}.${key}" => merge(price, {
        product_slug = slug
        price_key    = key
      })
    }
  ]...)

  product_custom_data = {
    for slug, product in var.products : slug => merge(
      product.custom_data,
      var.inject_catalog_key ? { catalog_key = slug } : {}
    )
  }

  price_custom_data = {
    for id, price in local.prices : id => merge(
      price.custom_data,
      var.inject_catalog_key ? { catalog_key = id } : {}
    )
  }
}

resource "paddle_product" "this" {
  for_each = var.products

  name         = each.value.name
  tax_category = each.value.tax_category
  description  = each.value.description
  image_url    = each.value.image_url
  type         = each.value.type
  custom_data  = length(local.product_custom_data[each.key]) == 0 ? null : jsonencode(local.product_custom_data[each.key])
}

# A Paddle price that customers already pay is not edited in place. When the
# money or the billing cycle changes, this record changes, which replaces the
# price (see replace_triggered_by below). Edits to names, descriptions, tax
# mode, quantity limits and custom data stay in place.
resource "terraform_data" "price_terms" {
  for_each = local.prices

  input = {
    amount        = each.value.amount
    currency_code = each.value.currency_code
    interval      = each.value.interval
    frequency     = each.value.interval == null ? null : each.value.frequency
    revision      = each.value.revision
  }
}

resource "paddle_price" "this" {
  for_each = local.prices

  product_id  = paddle_product.this[each.value.product_slug].id
  description = each.value.description
  name        = each.value.name
  tax_mode    = each.value.tax_mode

  unit_price = {
    amount        = each.value.amount
    currency_code = each.value.currency_code
  }

  billing_cycle = each.value.interval == null ? null : {
    interval  = each.value.interval
    frequency = each.value.frequency
  }

  quantity = {
    minimum = each.value.quantity_min
    maximum = each.value.quantity_max
  }

  custom_data = length(local.price_custom_data[each.key]) == 0 ? null : jsonencode(local.price_custom_data[each.key])

  lifecycle {
    # Create the new price before the old one is archived, so the new ID
    # exists before anything stops being sellable.
    create_before_destroy = true
    replace_triggered_by  = [terraform_data.price_terms[each.key]]
  }
}
