terraform {
  required_version = ">= 1.5.0"

  required_providers {
    paddle = {
      source = "vivantel/paddle"
      # A published module should allow a range. The root configuration that
      # consumes this module pins the exact provider version and commits the
      # lock file.
      version = ">= 0.8.3, < 0.9.0"
    }
  }
}
