provider "splunk" {
  url                  = var.splunk_url
  username             = var.splunk_username
  password             = var.splunk_password
  insecure_skip_verify = var.insecure_skip_verify
}
