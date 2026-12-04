# Paddle catalog Terraform module

Manages a [Paddle Billing](https://developer.paddle.com) product catalog from one map. Each entry in `products` becomes a Paddle product, and each entry in its `prices` map becomes a Paddle price. Adding, changing or removing a product is a one-entry edit.

It uses the community [`vivantel/paddle`](https://registry.terraform.io/providers/vivantel/paddle/latest) provider, which is not an official Paddle provider. The module does not store or read any secret itself; the provider takes the API key.

## Requirements

| Name | Version |
| --- | --- |
| Terraform | `>= 1.5.0` (validated on 1.5, tested on 1.13 and 1.14; `terraform test` needs 1.7 or later) |
| `vivantel/paddle` provider | `>= 0.8.3, < 0.9.0` |

Pin the exact provider version in your root configuration and commit the lock file. Terraform 1.14 is only needed for the provider's one-off actions, which this module does not use.

## Usage

```hcl
terraform {
  required_providers {
    paddle = {
      source  = "vivantel/paddle"
      version = "0.8.3"
    }
  }
}

# api_key is read from the PADDLE_API_KEY environment variable when unset.
# environment defaults to "sandbox", which cannot charge real cards.
provider "paddle" {
  environment = "sandbox"
}

module "catalog" {
  source  = "nomatronio/catalog/paddle"
  version = "~> 0.1"

  products = {
    starter = {
      name         = "Example Starter"
      tax_category = "saas"
      prices = {
        monthly = {
          description = "Example Starter, billed monthly"
          amount      = "1000" # 10.00, lowest currency denomination, as a string
          interval    = "month"
        }
      }
    }
  }
}
```

To add a product, add one more entry to `products`:

```hcl
    seats = {
      name         = "Example Extra Seats"
      tax_category = "saas"
      prices = {
        monthly = {
          description = "Example extra seats, billed monthly"
          amount      = "900"
          interval    = "month"
        }
      }
    }
```

## How the module treats changes

Everything uses `for_each` keyed by the slugs you choose. Nothing depends on order, so adding or removing an entry never touches the others.

| You change | What happens |
| --- | --- |
| Add a product or price entry | A new Paddle product or price is created. |
| Product name, description, image, tax category, custom data | Updated in place. The ID stays the same. |
| Price name, description, tax mode, quantity limits, custom data | Updated in place. The ID stays the same. |
| Price `amount`, `currency_code`, `interval`, `frequency` or `revision` | The price is replaced. A new Paddle price is created first, then the old one is archived. The price ID in the outputs changes. |
| Remove a product or price entry | The Paddle object is archived. Paddle has no delete for catalog entities. |
| Rename a slug or price key | Treated as a remove plus an add: the old object is archived and a new one is created with a new ID. Use a `moved` block to rename safely. |

Why prices are replaced rather than edited: a Paddle price is the record that checkouts and subscriptions point at. Editing the amount of a live price in place changes what new buyers pay under an ID that existing records already use. Creating a new price leaves the old record intact. The cost is a new price ID, so anything that stores price IDs (an app, a database) must pick up the new value from the outputs. To retire a price you no longer sell, remove its entry.

Archived objects stay in Paddle and can be restored from the Paddle dashboard or API. The provider does not restore them: if someone archives an object outside Terraform, the provider reads it as archived and does not change it back.

To stop managing an object without archiving it, run `terraform state rm` on it first, then delete the map entry.

Always read the plan before applying. Removals and price replacements are the two cases that change what is sellable.

## Limits

These come from provider v0.8.3, checked against its source:

- No `trial_period` and no `unit_price_overrides` (country prices) on prices. Create those outside Terraform.
- Product and price `status` is read-only. You cannot create an archived object from configuration.
- Removing `custom_data` from a configuration does not clear it in Paddle, because an omitted field means "unchanged" in Paddle's update call.
- Creating a product or price has no duplicate check. If a create request times out after Paddle accepted it, a rerun can create a second object. Check the Paddle dashboard after any failed apply.

## Inputs

| Name | Type | Default | Description |
| --- | --- | --- | --- |
| `products` | `map(object)` | n/a | Products keyed by slug, each with a `prices` map. See `variables.tf` for every field. |
| `inject_catalog_key` | `bool` | `true` | Add a `catalog_key` entry to each object's `custom_data` (the slug, or `slug.price_key`). |

## Outputs

| Name | Description |
| --- | --- |
| `product_ids` | Map of product slug to Paddle product ID. |
| `price_ids` | Map of `<slug>.<price key>` to Paddle price ID. |
| `products` | Map of slug to `{ id, status, price_ids }`, with price IDs keyed by price key. |

## Importing existing Paddle products

Use this when products and prices already exist in Paddle and you want Terraform to adopt them without creating duplicates.

1. Write the module entries so the slugs, amounts, intervals and names match what is in Paddle.
2. Find the IDs in the Paddle dashboard (`pro_...` for products, `pri_...` for prices).
3. Add `import` blocks to the root module, or run `terraform import` once per object:

```hcl
import {
  to = module.catalog.paddle_product.this["starter"]
  id = "pro_01example"
}

import {
  to = module.catalog.paddle_price.this["starter.monthly"]
  id = "pri_01example"
}
```

```shell
terraform import 'module.catalog.paddle_product.this["starter"]' pro_01example
terraform import 'module.catalog.paddle_price.this["starter.monthly"]' pri_01example
```

4. Run `terraform plan` and read it before applying. Expect in-place updates (the module adds `catalog_key` to custom data) and no replacements. If the plan shows a price replacement, an amount, currency or interval in your entry does not match Paddle. Fix the entry rather than applying.

The module also creates one `terraform_data` record per price. It holds the terms that trigger replacement, and it is not imported.

## Examples

- [`examples/basic`](examples/basic) creates one product with one price.
- [`examples/complete`](examples/complete) creates a plan with monthly and yearly prices, a recurring add-on and a one-time fee.

Both use made-up names and amounts.

## Tests

`terraform test` runs mock-provider tests that never call Paddle.

## License

Licensed under the Apache License, Version 2.0. See [LICENSE](LICENSE).
