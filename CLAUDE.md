# CLAUDE.md

## Project

POC of **Observability as Code** using **Splunk** and **Terraform**. Splunk runs locally in Docker; Terraform manages Splunk objects (indexes, saved searches/alerts, etc.) declaratively.

## Stack

- Splunk Enterprise (`splunk/splunk:latest`) via `docker-compose.yml`
- Terraform with the `splunk/splunk` provider
- Provider talks to the Splunk management API at `https://localhost:8089`

## Layout

```
.
├── docker-compose.yml   # Local Splunk (UI 8000, HEC 8088, API 8089)
├── CLAUDE.md
├── docs/                # Splunk REST API reference as markdown (downloaded)
├── knowledge/           # Generated OAS + endpoint model from docs/ (see knowledge/README.md)
└── terraform/           # see terraform/README.md
    ├── modules/em_api/  # index + no-logs alert
    └── environments/    # dev, prd (separate roots and state)
```

## Commands

- Start Splunk: `docker compose up -d` (first boot takes a few minutes)
- Stop Splunk: `docker compose down` (add `-v` to wipe data)
- Terraform: `cd terraform/environments/prd && terraform init && terraform plan && terraform apply`

## Conventions

- **Everything in Splunk is managed by Terraform.** Do not create indexes, alerts or dashboards through the UI; define them in code.
- **Index names must be lowercase** (Splunk rejects uppercase), e.g. `em_api_prd`, not `em_api_PRD`.
- Naming: `<domain>_<service>_<env>` for indexes; alert titles prefixed with the service name.
- Local Splunk uses a self-signed cert, so the provider must set `insecure_skip_verify = true` (local only).
- Credentials come from variables or env vars (`SPLUNK_PASSWORD`, `TF_VAR_*`). Never hardcode them or commit `.tfstate`, `*.tfvars` or `.env`.
- Keep it minimal: this is a POC, so avoid extra modules, abstractions or services unless asked.

## Initial scope

- Index: `em_api_prd`
- Saved searches / alerts defined as `splunk_saved_searches` resources
- Inventory query for existing alerts: `| rest /servicesNS/-/-/saved/searches splunk_server=local count=0`
