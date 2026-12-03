terraform {
  required_version = ">= 1.6"

  required_providers {
    splunk = {
      source  = "splunk/splunk"
      version = "~> 1.6"
    }
  }
}
