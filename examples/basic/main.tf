# Example data only. Names and amounts are made up.
module "catalog" {
  source = "../.."

  products = {
    starter = {
      name         = "Example Starter"
      tax_category = "saas"
      description  = "Example subscription plan."
      prices = {
        monthly = {
          description = "Example Starter, billed monthly"
          name        = "Monthly"
          amount      = "1000" # 10.00 in a two-decimal currency
          interval    = "month"
        }
      }
    }
  }
}
