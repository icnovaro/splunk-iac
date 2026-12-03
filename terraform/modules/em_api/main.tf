locals {
  service = "em-api"
}

resource "splunk_indexes" "this" {
  name                   = var.index_name
  max_total_data_size_mb = var.max_total_data_size_mb
}

# No-data alert: absence of logs is often the real outage.
resource "splunk_saved_searches" "no_logs" {
  name        = "${local.service} - ${var.environment} - no logs received"
  description = "Fires when index=${var.index_name} receives no events in ${var.no_data_window}. Runbook: TODO."
  search      = "index=${var.index_name} | stats count | where count=0"

  is_scheduled           = true
  cron_schedule          = var.alert_cron
  dispatch_earliest_time = var.no_data_window
  dispatch_latest_time   = "now"

  alert_type       = "number of events"
  alert_comparator = "greater than"
  alert_threshold  = "0"
  alert_severity   = 4 # ERROR

  # Throttle to avoid alert storms while the outage lasts.
  alert_suppress        = true
  alert_suppress_period = "30m"

  acl {
    app     = var.alert_app
    owner   = var.alert_owner
    sharing = "app"
  }

  depends_on = [splunk_indexes.this]
}
