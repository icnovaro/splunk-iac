# Observability as Code with Splunk and Terraform (POC)

Local Splunk in Docker, plus a script that sends sample logs to it. Terraform will manage Splunk objects (indexes, alerts) as code.

## Contents

| Path | Purpose |
|------|---------|
| `docker-compose.yml` | Local Splunk (UI 8000, HEC 8088, API 8089) with persistent volumes |
| `log_generator.py` | Generates event-management-api style traces and sends them to Splunk HEC |
| `log_examples/` | Sample log and search used as the model for the generator |
| `CLAUDE.md` | Project instructions for Claude Code |

## Prerequisites

- Docker with Compose
- Python 3.11+ (dependencies in `requirements.txt`, installed in `.venv`)
- Terraform, or Docker to run it in a container (see `terraform/README.md`)

## Quick start

All commands are for PowerShell on Windows.

1. Start Splunk (the first boot takes a few minutes):
   ```
   docker compose up -d
   ```
2. Open http://localhost:8000 and log in as `admin` / `ChangeMe123!`.
3. Create the index and the alert with Terraform (see `terraform/README.md`; do not create the index by hand):
   ```
   .\terraform\tf.ps1 prd init
   .\terraform\tf.ps1 prd apply
   ```
   If you already created `em_api_prd` manually, import it first: `.\terraform\tf.ps1 prd import module.em_api.splunk_indexes.this em_api_prd`.
4. Set up the Python environment (once):
   ```
   py -3 -m venv .venv
   .\.venv\Scripts\Activate.ps1
   pip install -r requirements.txt
   ```
5. Send logs:
   ```
   $env:SPLUNK_HEC_TOKEN = "00000000-0000-0000-0000-000000000001"
   python log_generator.py --traces 5 --interval 1
   ```
6. Search `index=em_api_prd` in Splunk.

Use `python log_generator.py --dry-run` to print events without sending them.

## Configuration

| Variable | Default | Used by |
|----------|---------|---------|
| `SPLUNK_PASSWORD` | `ChangeMe123!` | docker-compose |
| `SPLUNK_HEC_TOKEN` | `00000000-0000-0000-0000-000000000001` | docker-compose, log_generator |
| `SPLUNK_HEC_URL` | `https://localhost:8088/services/collector/event` | log_generator |
| `SPLUNK_INDEX` | `em_api_prd` | log_generator |

These defaults are for local use only. Override them for the current PowerShell session (e.g. `$env:SPLUNK_PASSWORD = "..."`) or in an untracked `.env` file next to `docker-compose.yml`.

## Notes

- Splunk index names must be lowercase (`em_api_prd`, not `em_api_PRD`).
- Data and config live in the `splunk-var` and `splunk-etc` volumes. `docker compose down -v` deletes them.
- The generator skips TLS verification because the local certificate is self-signed. Use `--verify-tls` to enable it.

## Useful query

List all saved searches and alerts with their raw search:
```
| rest /servicesNS/-/-/saved/searches splunk_server=local count=0
| search is_scheduled=1 OR alert_type!="always" OR actions=*
| table title search
| sort title
```
