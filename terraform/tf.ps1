<#
Run Terraform in Docker for one environment, from any folder.
Usage:  .\terraform\tf.ps1 prd init
        .\terraform\tf.ps1 prd plan
        .\terraform\tf.ps1 dev apply
Env vars (optional): SPLUNK_PASSWORD (default ChangeMe123!), SPLUNK_URL (default host.docker.internal:8089)
#>
param(
    [Parameter(Mandatory)][ValidateSet("dev", "prd")][string]$Environment,
    [Parameter(Mandatory, ValueFromRemainingArguments)][string[]]$TerraformArgs
)

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$password = if ($env:SPLUNK_PASSWORD) { $env:SPLUNK_PASSWORD } else { "ChangeMe123!" }
$url = if ($env:SPLUNK_URL) { $env:SPLUNK_URL } else { "host.docker.internal:8089" }

docker run --rm -it `
    -v "${repoRoot}:/work" `
    -w "/work/terraform/environments/$Environment" `
    -e "TF_VAR_splunk_password=$password" `
    -e "TF_VAR_splunk_url=$url" `
    hashicorp/terraform:latest @TerraformArgs
