# Example data only. Names and amounts are made up.
module "catalog" {
  source = "../.."

  products = {
    # A subscription plan with a monthly and a yearly price.
    team = {
      name         = "Example Team"
      tax_category = "saas"
      description  = "Example subscription plan."
      custom_data  = { tier = "team" }
      prices = {
        monthly = {
          description = "Example Team, billed monthly"
          name        = "Monthly"
          amount      = "5000"
          interval    = "month"
        }
        yearly = {
          description = "Example Team, billed yearly"
          name        = "Yearly"
          amount      = "50000"
          interval    = "year"
        }
      }
    }

    # A recurring add-on. A subscription on a yearly plan needs the add-on to
    # have a yearly price too, because every item shares one billing period.
    seats = {
      name         = "Example Extra Seats"
      tax_category = "saas"
      prices = {
        monthly = {
          description  = "Example extra seats, billed monthly"
          name         = "Monthly"
          amount       = "900"
          interval     = "month"
          quantity_max = 50
        }
        yearly = {
          description  = "Example extra seats, billed yearly"
          name         = "Yearly"
          amount       = "9500"
          interval     = "year"
          quantity_max = 50
        }
      }
    }

    # A one-time charge: no interval.
    onboarding = {
      name         = "Example Onboarding"
      tax_category = "implementation-services"
      prices = {
        one_time = {
          description  = "Example one-time onboarding fee"
          amount       = "20000"
          quantity_max = 1
        }
      }
    }
  }
}
