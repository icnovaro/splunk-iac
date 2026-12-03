variable "environment" {
  description = "Environment suffix used in names (dev, prd)."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]+$", var.environment))
    error_message = "environment must be lowercase alphanumeric (Splunk index names must be lowercase)."
  }
}

variable "index_name" {
  description = "Splunk index for the event-management API logs. Must be lowercase."
  type        = string

  validation {
    condition     = var.index_name == lower(var.index_name)
    error_message = "index_name must be lowercase."
  }
}

variable "max_total_data_size_mb" {
  description = "Maximum size of the index in MB."
  type        = number
  default     = 5000
}

variable "no_data_window" {
  description = "Look-back window for the no-data alert (Splunk time modifier)."
  type        = string
  default     = "-15m"
}

variable "alert_cron" {
  description = "Cron schedule of the no-data alert."
  type        = string
  default     = "*/5 * * * *"
}

variable "alert_app" {
  description = "Splunk app that owns the alert."
  type        = string
  default     = "search"
}

variable "alert_owner" {
  description = "Splunk user that owns the alert."
  type        = string
  default     = "admin"
}
