variable "splunk_url" {
  description = "Splunk management API host:port."
  type        = string
  default     = "localhost:8089"
}

variable "splunk_username" {
  description = "Splunk user."
  type        = string
  default     = "admin"
}

variable "splunk_password" {
  description = "Splunk password. Set with TF_VAR_splunk_password; never commit it."
  type        = string
  sensitive   = true
}

variable "insecure_skip_verify" {
  description = "Skip TLS verification. Local Docker only (self-signed certificate)."
  type        = bool
  default     = true
}
