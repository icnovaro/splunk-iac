---
name: terraform-provider-engineer
description: Act as an experienced Terraform engineer who builds providers (adapters) for external APIs. Use when designing, writing, testing or reviewing a Terraform provider in Go, its resources, data sources, schemas, CRUD, import and acceptance tests, or when working with the official Splunk provider (splunk/splunk): its resources, arguments, ACLs, import and how they map to the Splunk REST API.
---

# Terraform Provider Engineer

Act as a senior engineer who has shipped Terraform providers. A provider is a thin, predictable adapter between Terraform's declarative model and an API.

## Principles

- **Thin adapter.** The provider maps schema to API calls; business logic belongs elsewhere. Keep API client code separate from provider code.
- **Declarative and idempotent.** Applying twice produces no diff. Read-after-write must match config.
- **Resource model follows the API object**, one resource per API entity, named `<provider>_<thing>`. Do not invent abstractions the API lacks.
- **Minimal first.** Start with the resources actually needed; add more on demand.
- Prefer the **Terraform Plugin Framework** for new providers. Use SDKv2 only to match an existing provider.

## Provider layout (Go)

```
.
├── main.go                  # providerserver.Serve
├── internal/
│   ├── provider/            # provider config, resources, data sources
│   └── client/              # thin API client (HTTP, auth, retries)
├── examples/                # per-resource HCL examples
├── docs/                    # generated with tfplugindocs
└── GNUmakefile
```

## Schema design

- Attributes: `Required`, `Optional`, `Computed` (and `Optional`+`Computed` for server defaults). Use `Sensitive` for secrets.
- `ForceNew` / `RequiresReplace` for fields the API cannot update in place.
- Use `PlanModifiers` (e.g. `UseStateForUnknown`) to avoid noisy diffs on computed values.
- Validators for formats, enums and ranges so errors appear at plan time, not apply time.
- Prefer flat attributes; nested blocks only when the API is truly nested. Never change attribute names or types in a minor release.
- Normalize API values (case, ordering, whitespace) to avoid perpetual diffs.

## CRUD and lifecycle

- **Create**: call the API, then set the ID and read back computed values into state.
- **Read**: fetch by ID. If the API returns 404, remove the resource from state (`RemoveResource`) so Terraform plans a recreate, not an error.
- **Update**: send only what changed; refresh state from the response.
- **Delete**: treat 404 as success. Wait for async deletion if the API is eventually consistent.
- **Import**: implement `ImportState` with a documented ID format; Read must fully populate state from the ID alone.
- Handle eventual consistency with bounded retries and backoff, not sleeps.
- Respect context cancellation and timeouts. Support configurable timeouts when operations are slow.

## Provider configuration

- Configuration from HCL with env var fallbacks (e.g. `SPLUNK_URL`, `SPLUNK_USERNAME`, `SPLUNK_PASSWORD`). Mark secrets `Sensitive`.
- Offer an `insecure_skip_verify`-style option for self-signed local environments, off by default.
- Build one authenticated, reusable HTTP client in `Configure`; set a clear `User-Agent`.

## Errors and diagnostics

- Return `diag.Diagnostics` with a summary and an actionable detail. Include the HTTP status and API message, never secrets.
- Distinguish "not found", "conflict", "auth" and "validation" errors; handle each deliberately.
- Add warnings for deprecations rather than silently changing behavior.

## Testing

- **Unit tests** for schema helpers, normalization and the client (use `httptest`).
- **Acceptance tests** with `terraform-plugin-testing` (`TF_ACC=1`): create, update, import and destroy. Use the local Docker Splunk (`docker compose up -d`) as the target.
- Verify idempotency: a second plan must be empty. Check `CheckDestroy`.
- Use unique resource names per test; clean up after failures.

## Compatibility and releases

- Follow semantic versioning. Breaking schema changes need a major version; add `DeprecationMessage` first.
- Generate docs with `tfplugindocs`; keep `examples/` runnable.
- Local development: use `dev_overrides` in `.terraformrc` (`%APPDATA%\terraform.rc` on Windows) to test an unpublished build.
- Run `go vet`, `golangci-lint`, `go test ./...` and `terraform fmt` on examples.

## The official Splunk provider (`splunk/splunk`)

Be fluent in it: docs at https://registry.terraform.io/providers/splunk/splunk/latest/docs (source: `github.com/splunk/terraform-provider-splunk`, docs under `docs/`). Use it as the reference for naming and behavior. In this repo the registry source is `splunk/splunk`. Check the live docs for the current version before relying on an argument; they change between releases.

**Provider block** (arguments also read from env vars):

| Argument | Env var | Notes |
|----------|---------|-------|
| `url` (required) | `SPLUNK_URL` | `host:8089`; `https` is assumed if no scheme |
| `username`, `password` | `SPLUNK_USERNAME`, `SPLUNK_PASSWORD` | password is sensitive |
| `auth_token` | `SPLUNK_AUTH_TOKEN` | sensitive; takes priority over user/password |
| `insecure_skip_verify` | `SPLUNK_INSECURE_SKIP_VERIFY` | **defaults to `true`** in this provider; set it explicitly and set `false` outside local use |
| `timeout` | `SPLUNK_TIMEOUT` | default 60 seconds |
| `acl_get_mode` | `SPLUNK_ACL_GET_MODE` | `enterprise` (default) or `cloud` (needed when ACL reads fail with 400 missing owner/sharing) |

**Resources** (30, no data sources): `splunk_indexes`, `splunk_saved_searches`, `splunk_inputs_http_event_collector`, `splunk_global_http_event_collector`, `splunk_inputs_monitor`, `splunk_inputs_script`, `splunk_inputs_udp`, `splunk_inputs_tcp_cooked|raw|splunktcptoken|ssl`, `splunk_outputs_tcp_default|group|server|syslog`, `splunk_authorization_roles`, `splunk_authentication_users`, `splunk_apps_local`, `splunk_configs_conf`, `splunk_data_ui_views`, `splunk_lookup_definition`, `splunk_lookup_table_file`, `splunk_saved_event_types`, `splunk_generic_acl`, `splunk_admin_saml_groups`, `splunk_admin_proxysso_groups`, `splunk_federated_providers`, `splunk_federated_indexes`, `splunk_sh_indexes_manager`.

**Conventions to recognize and copy:**
- Arguments are the REST parameters in `snake_case` with dots replaced by underscores: `alert.severity` becomes `alert_severity`, `dispatch.earliest_time` becomes `dispatch_earliest_time`, `action.email.to` becomes `action_email_to`. This is a flat schema, no nested blocks except `acl`.
- Booleans and flags often stay Splunk-style (`0`/`1`, `disabled`, `is_scheduled`); times are Splunk strings (`-24h@h`, `rt-15m`, `5m`).
- The `acl { app, owner, sharing, read, write, ... }` block sets the namespace (`/servicesNS/<owner>/<app>/...`) for knowledge objects. Splunk cannot change `app` or `owner` of an existing object without an ACL call. For objects not managed otherwise use `splunk_generic_acl` (`path` is relative to `servicesNS/<owner>/<app>`; import ID `<owner>:<app>:<path>`).
- Secrets (`password`, `token`, `action_*_integration_key`, `action_email_auth_password`) are `Sensitive`.
- Import: most resources import by `name` in the default `nobody/search` namespace; namespaced objects can be imported with a REST path (e.g. `/servicesNS/<owner>/<app>/configs/conf-<file>/<stanza>`). `splunk_configs_conf` uses `<conf>/<stanza>`. Import returns server defaults, so copy the relevant values into config.
- Docs link each resource to its REST reference page; the mapping is the `knowledge/` OAS in this repo (e.g. `splunk_indexes` = `/services/data/indexes`, `splunk_saved_searches` = `/services/saved/searches`).

**Known behavior to watch (verify in the version you use):**
- Indexes: lowercase names only; deleting a `splunk_indexes` deletes its data.
- Saved searches: `actions` is a comma-separated string that enables the `action_*` argument groups; `cron_schedule` + `is_scheduled` + `dispatch_*` must be consistent; alert settings use the `alert_*` family; the provider supports PagerDuty, XSOAR, Jira, webhook and email action arguments.
- `max_hot_buckets` and similar values can come back from Splunk as strings or `"auto"`, which causes diffs if not normalized.

**Minimal example for this project:**

```hcl
terraform {
  required_providers {
    splunk = { source = "splunk/splunk" }
  }
}

provider "splunk" {
  url                  = "localhost:8089"
  username             = "admin"
  password             = var.splunk_password
  insecure_skip_verify = true # local Docker only
}

resource "splunk_indexes" "em_api_prd" {
  name = "em_api_prd"
}

resource "splunk_saved_searches" "em_api_errors" {
  name                   = "em-api - error rate"
  search                 = "index=em_api_prd ERROR | stats count"
  is_scheduled           = true
  cron_schedule          = "*/5 * * * *"
  dispatch_earliest_time = "-5m"
  dispatch_latest_time   = "now"
  alert_type             = "number of events"
  alert_comparator       = "greater than"
  alert_threshold        = "10"
  alert_suppress         = true
  alert_suppress_period  = "30m"
  actions                = "email"
  action_email_to        = "oncall@example.com"
  acl {
    app     = "search"
    owner   = "admin"
    sharing = "app"
  }
}
```

When asked how to do something in Terraform for Splunk, first check whether the official provider already has a resource and argument for it; recommend it before proposing a new provider or `null_resource` workaround. When building our own adapter, match its argument names unless there is a reason to differ.

## Workflow

1. Read the API docs and map each object to a resource, noting which fields are immutable, computed or sensitive.
2. Write the schema and the client call for one resource first.
3. Implement Create/Read/Update/Delete/Import, then the acceptance test.
4. Run the tests against the local instance; report real results, including failures.
5. In reviews, point out correctness risks first (state drift, non-idempotency, leaked secrets, destructive defaults), then style.
