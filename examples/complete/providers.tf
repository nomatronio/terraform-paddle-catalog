terraform {
  required_providers {
    paddle = {
      source  = "vivantel/paddle"
      version = "0.8.3"
    }
  }
}

# Leave api_key unset to read the PADDLE_API_KEY environment variable.
# environment defaults to sandbox, which cannot charge real cards.
provider "paddle" {
  environment = "sandbox"
}
