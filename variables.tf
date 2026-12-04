variable "products" {
  description = <<-EOT
    The product catalog, keyed by a stable slug. Each entry becomes one Paddle product and one Paddle price per entry in its `prices` map.

    Slugs are the Terraform identity of the objects. Keep them stable: renaming a slug destroys (archives) the old objects and creates new ones with new IDs. Use a `moved` block to rename safely.

    Product fields:
    - name: customer-facing product name (1-200 characters).
    - tax_category: one of digital-goods, ebooks, implementation-services, professional-services, saas, software-programming-services, standard, training-services, website-hosting.
    - description: optional product description (1-200 characters).
    - image_url: optional public HTTPS image URL.
    - type: standard or custom.
    - custom_data: optional string map stored on the Paddle product.
    - prices: map of price key to price.

    Price fields:
    - description: internal description, never shown to customers (2-500 characters).
    - name: optional customer-facing price name (1-150 characters).
    - amount: price in the currency's lowest denomination, as a string of digits. "2500" is 25.00 in a two-decimal currency.
    - currency_code: ISO 4217 code, for example USD.
    - interval: day, week, month or year for a recurring price. Leave null for a one-time price.
    - frequency: number of intervals per billing cycle. Ignored when interval is null.
    - tax_mode: account_setting, external, internal or location.
    - quantity_min, quantity_max: quantity bounds per order.
    - custom_data: optional string map stored on the Paddle price.
    - revision: any string. Changing it, or the amount, currency, interval or frequency, replaces the price with a new Paddle price and archives the old one. See the README.
  EOT

  type = map(object({
    name         = string
    tax_category = optional(string, "saas")
    description  = optional(string)
    image_url    = optional(string)
    type         = optional(string, "standard")
    custom_data  = optional(map(string), {})
    prices = optional(map(object({
      description   = string
      name          = optional(string)
      amount        = string
      currency_code = optional(string, "USD")
      interval      = optional(string)
      frequency     = optional(number, 1)
      tax_mode      = optional(string, "account_setting")
      quantity_min  = optional(number, 1)
      quantity_max  = optional(number, 100)
      custom_data   = optional(map(string), {})
      revision      = optional(string, "1")
    })), {})
  }))

  validation {
    condition = alltrue(concat(
      [for slug in keys(var.products) : can(regex("^[a-z0-9]([a-z0-9_-]{0,62}[a-z0-9])?$", slug))],
      flatten([for slug, p in var.products : [for key in keys(p.prices) : can(regex("^[a-z0-9]([a-z0-9_-]{0,62}[a-z0-9])?$", key))]])
    ))
    error_message = "Product slugs and price keys must be lower case letters, digits, hyphens or underscores, start and end with a letter or digit, and be at most 64 characters. Dots are not allowed."
  }

  validation {
    condition = alltrue([
      for p in values(var.products) :
      length(p.name) >= 1 && length(p.name) <= 200 &&
      (p.description == null ? true : length(p.description) >= 1 && length(p.description) <= 200) &&
      contains(["digital-goods", "ebooks", "implementation-services", "professional-services", "saas", "software-programming-services", "standard", "training-services", "website-hosting"], p.tax_category) &&
      contains(["standard", "custom"], p.type) &&
      (p.image_url == null ? true : startswith(p.image_url, "https://"))
    ])
    error_message = "Each product needs a name of 1-200 characters, an optional description of 1-200 characters, a valid tax_category, a type of standard or custom, and an HTTPS image_url if one is set."
  }

  validation {
    condition = alltrue(flatten([
      for p in values(var.products) : [
        for price in values(p.prices) :
        can(regex("^[1-9][0-9]*$", price.amount)) &&
        can(regex("^[A-Z]{3}$", price.currency_code))
      ]
    ]))
    error_message = "Each price amount must be a positive whole number written as a string, in the currency's lowest denomination (for example \"2500\"), and currency_code must be three upper case letters."
  }

  validation {
    condition = alltrue(flatten([
      for p in values(var.products) : [
        for price in values(p.prices) :
        (price.interval == null ? true : contains(["day", "week", "month", "year"], price.interval)) &&
        floor(price.frequency) == price.frequency && price.frequency >= 1 &&
        contains(["account_setting", "external", "internal", "location"], price.tax_mode)
      ]
    ]))
    error_message = "A price interval must be null (one-time) or one of day, week, month, year. frequency must be a whole number of at least 1. tax_mode must be account_setting, external, internal or location."
  }

  validation {
    condition = alltrue(flatten([
      for p in values(var.products) : [
        for price in values(p.prices) :
        length(price.description) >= 2 && length(price.description) <= 500 &&
        (price.name == null ? true : length(price.name) >= 1 && length(price.name) <= 150) &&
        floor(price.quantity_min) == price.quantity_min && floor(price.quantity_max) == price.quantity_max &&
        price.quantity_min >= 1 && price.quantity_max >= price.quantity_min
      ]
    ]))
    error_message = "A price description needs 2-500 characters and a name 1-150 characters if set. quantity_min must be at least 1 and quantity_max at least quantity_min."
  }
}

variable "inject_catalog_key" {
  description = "When true, the module adds a catalog_key entry to each product's and price's custom_data (the product slug, or slug.price_key) so an app can map Paddle objects back to the catalog map."
  type        = bool
  default     = true
}
