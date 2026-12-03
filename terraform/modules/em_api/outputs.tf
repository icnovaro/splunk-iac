output "index_name" {
  description = "Name of the managed index."
  value       = splunk_indexes.this.name
}

output "alert_name" {
  description = "Name of the no-data alert."
  value       = splunk_saved_searches.no_logs.name
}
