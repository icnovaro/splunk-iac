# Terraform

```
terraform/
├── modules/em_api/        # index + no-logs alert, shared by all environments
└── environments/
    ├── dev/               # index em_api_dev
    └── prd/               # index em_api_prd
```

Each environment is its own root module with its own state. Run commands from the environment folder, not from `terraform\` (it has no `.tf` files). All commands are PowerShell.

## Option A: native Terraform

```
cd terraform\environments\prd
$env:TF_VAR_splunk_password = "ChangeMe123!"
terraform init
terraform fmt -recursive ..\..
terraform validate
terraform plan -out tfplan
terraform apply tfplan
```

## Option B: Terraform in Docker

Use this when Windows Application Control blocks the provider binary (error: `An Application Control policy has blocked this file` on `terraform-provider-splunk_*.exe`). The provider then runs as a Linux binary inside the container.

Use the wrapper script. It works from any folder, because it mounts the repo root itself:

```
.\terraform\tf.ps1 prd init
.\terraform\tf.ps1 prd validate
.\terraform\tf.ps1 prd plan
.\terraform\tf.ps1 prd apply
```

(From inside `terraform\`, use `.\tf.ps1 prd plan`.) If you previously ran native Terraform, delete the old provider first: `Remove-Item -Recurse -Force terraform\environments\prd\.terraform`.

- The container reaches the local Splunk at `host.docker.internal:8089` (set by `TF_VAR_splunk_url`).
- The repo root is mounted so `../../modules` resolves (running `docker run` by hand from an environment folder breaks this, which gives "No configuration files"). State is written to `terraform/environments/prd/terraform.tfstate` on your disk.
- Use `dev` instead of `prd` for the other environment. Defaults: `SPLUNK_PASSWORD=ChangeMe123!`, `SPLUNK_URL=host.docker.internal:8089` (override with those env vars). Do not mix native and Docker runs without deleting `.terraform` first (the provider binaries differ by platform).
- Alternatively, ask IT to allow `terraform-provider-splunk_*.exe` and use Option A.

## Notes

- The alert `em-api - prd - no logs received` runs every 5 minutes and fires when `index=em_api_prd` has no events in the last 15 minutes. Check it under Activity > Triggered Alerts. Send logs with `log_generator.py` to make it stop firing.
- Provider is pinned to `~> 1.6` (`splunk/splunk`); commit `.terraform.lock.hcl`.
- Local state is used for the POC. Use a remote backend with locking for shared environments.
- Deleting `splunk_indexes` deletes its data. Read the plan before applying.
- dev and prd share the one local Splunk, so each has its own index name.
