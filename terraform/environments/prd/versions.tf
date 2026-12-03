terraform {
  required_version = ">= 1.6"

  required_providers {
    splunk = {
      source  = "splunk/splunk"
      version = "~> 1.6"
    }
  }

  # Local state for the POC. Use a remote backend with locking for shared environments.
  backend "local" {
    path = "terraform.tfstate"
  }
}
