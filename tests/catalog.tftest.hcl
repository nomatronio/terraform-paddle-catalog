mock_provider "paddle" {}

variables {
  products = {
    starter = {
      name         = "Example Starter"
      tax_category = "saas"
      description  = "Example starter plan."
      prices = {
        monthly = {
          description = "Example Starter monthly"
          name        = "Monthly"
          amount      = "1000"
          interval    = "month"
        }
        yearly = {
          description = "Example Starter yearly"
          name        = "Yearly"
          amount      = "11000"
          interval    = "year"
        }
      }
    }
    setup = {
      name         = "Example Setup Fee"
      tax_category = "implementation-services"
      prices = {
        one_time = {
          description  = "Example one-time setup fee"
          amount       = "25000"
          quantity_max = 1
        }
      }
    }
  }
}

run "creates_one_product_per_entry_and_one_price_per_price_entry" {
  command = apply

  assert {
    condition     = toset(keys(output.product_ids)) == toset(["starter", "setup"])
    error_message = "Each map entry should produce one product keyed by its slug."
  }

  assert {
    condition     = toset(keys(output.price_ids)) == toset(["starter.monthly", "starter.yearly", "setup.one_time"])
    error_message = "Each price entry should produce one price keyed by slug.price_key."
  }

  assert {
    condition     = toset(keys(output.products["starter"].price_ids)) == toset(["monthly", "yearly"])
    error_message = "The products output should nest price IDs by price key."
  }

  assert {
    condition     = paddle_price.this["setup.one_time"].billing_cycle == null
    error_message = "A price without an interval should be one-time."
  }

  assert {
    condition     = paddle_price.this["starter.monthly"].billing_cycle.interval == "month" && paddle_price.this["starter.monthly"].billing_cycle.frequency == 1
    error_message = "A monthly price should bill every one month."
  }

  assert {
    condition     = jsondecode(paddle_product.this["starter"].custom_data).catalog_key == "starter" && jsondecode(paddle_price.this["starter.yearly"].custom_data).catalog_key == "starter.yearly"
    error_message = "catalog_key should be injected into custom_data by default."
  }
}

run "adding_a_product_leaves_existing_ids_alone" {
  command = apply

  variables {
    products = {
      starter = {
        name         = "Example Starter"
        tax_category = "saas"
        description  = "Example starter plan."
        prices = {
          monthly = {
            description = "Example Starter monthly"
            name        = "Monthly"
            amount      = "1000"
            interval    = "month"
          }
          yearly = {
            description = "Example Starter yearly"
            name        = "Yearly"
            amount      = "11000"
            interval    = "year"
          }
        }
      }
      setup = {
        name         = "Example Setup Fee"
        tax_category = "implementation-services"
        prices = {
          one_time = {
            description  = "Example one-time setup fee"
            amount       = "25000"
            quantity_max = 1
          }
        }
      }
      addon = {
        name = "Example Add-on"
        prices = {
          monthly = {
            description = "Example Add-on monthly"
            amount      = "500"
            interval    = "month"
          }
        }
      }
    }
  }

  assert {
    condition     = output.price_ids["starter.monthly"] == run.creates_one_product_per_entry_and_one_price_per_price_entry.price_ids["starter.monthly"]
    error_message = "Adding a product must not change an existing price ID."
  }

  assert {
    condition     = contains(keys(output.price_ids), "addon.monthly")
    error_message = "The new product's price should exist."
  }
}

run "name_change_is_in_place_but_amount_change_replaces_the_price" {
  command = apply

  variables {
    products = {
      starter = {
        name         = "Example Starter Renamed"
        tax_category = "saas"
        description  = "Example starter plan."
        prices = {
          monthly = {
            description = "Example Starter monthly"
            name        = "Monthly renamed"
            amount      = "1200"
            interval    = "month"
          }
          yearly = {
            description = "Example Starter yearly"
            name        = "Yearly"
            amount      = "11000"
            interval    = "year"
          }
        }
      }
    }
  }

  assert {
    condition     = output.product_ids["starter"] == run.adding_a_product_leaves_existing_ids_alone.product_ids["starter"]
    error_message = "Renaming a product must not change its ID."
  }

  assert {
    condition     = output.price_ids["starter.yearly"] == run.adding_a_product_leaves_existing_ids_alone.price_ids["starter.yearly"]
    error_message = "An untouched price must keep its ID."
  }

  assert {
    condition     = output.price_ids["starter.monthly"] != run.adding_a_product_leaves_existing_ids_alone.price_ids["starter.monthly"]
    error_message = "Changing a price amount should replace the price with a new one."
  }
}

run "price_name_change_alone_keeps_the_price_id" {
  command = apply

  variables {
    products = {
      starter = {
        name         = "Example Starter Renamed"
        tax_category = "saas"
        description  = "Example starter plan."
        prices = {
          monthly = {
            description = "Example Starter monthly"
            name        = "Monthly renamed again"
            amount      = "1200"
            interval    = "month"
          }
          yearly = {
            description = "Example Starter yearly"
            name        = "Yearly"
            amount      = "11000"
            interval    = "year"
          }
        }
      }
    }
  }

  assert {
    condition     = output.price_ids["starter.monthly"] == run.name_change_is_in_place_but_amount_change_replaces_the_price.price_ids["starter.monthly"]
    error_message = "Changing only a price name must keep the same price ID."
  }
}

run "revision_bump_replaces_the_price" {
  command = apply

  variables {
    products = {
      starter = {
        name         = "Example Starter Renamed"
        tax_category = "saas"
        description  = "Example starter plan."
        prices = {
          monthly = {
            description = "Example Starter monthly"
            name        = "Monthly renamed again"
            amount      = "1200"
            interval    = "month"
            revision    = "2"
          }
          yearly = {
            description = "Example Starter yearly"
            name        = "Yearly"
            amount      = "11000"
            interval    = "year"
          }
        }
      }
    }
  }

  assert {
    condition     = output.price_ids["starter.monthly"] != run.price_name_change_alone_keeps_the_price_id.price_ids["starter.monthly"]
    error_message = "Bumping revision should replace the price."
  }
}

run "rejects_bad_amount" {
  command = plan

  variables {
    products = {
      bad = {
        name = "Example"
        prices = {
          monthly = {
            description = "Example bad amount"
            amount      = "49.99"
            interval    = "month"
          }
        }
      }
    }
  }

  expect_failures = [var.products]
}

run "rejects_dotted_slug" {
  command = plan

  variables {
    products = {
      "bad.slug" = {
        name = "Example"
      }
    }
  }

  expect_failures = [var.products]
}

run "rejects_bad_interval" {
  command = plan

  variables {
    products = {
      bad = {
        name = "Example"
        prices = {
          monthly = {
            description = "Example bad interval"
            amount      = "100"
            interval    = "fortnight"
          }
        }
      }
    }
  }

  expect_failures = [var.products]
}
