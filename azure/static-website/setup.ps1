# One-time Azure setup for the static website deployment.
# Run after 'az login':  .\setup.ps1 -StorageAccount <name>
param([Parameter(Mandatory = $true)][string]$StorageAccount)

function Assert-Ok { if ($LASTEXITCODE -ne 0) { throw "az command failed, see the message above" } }

$identity = "id-github-static-site"
# ops-katas uses the immutable OIDC subject: owner@id/repo@id
$subject = "repo:dmytrobaranov-labs@315472107/ops-katas@1463922805:environment:production"

$rg = az storage account show -n $StorageAccount --query resourceGroup -o tsv; Assert-Ok
$saId = az storage account show -n $StorageAccount --query id -o tsv; Assert-Ok

az storage blob service-properties update --account-name $StorageAccount --static-website `
  --index-document index.html --404-document 404.html --auth-mode key -o none; Assert-Ok

az identity create -g $rg -n $identity -o none; Assert-Ok
$clientId = az identity show -g $rg -n $identity --query clientId -o tsv; Assert-Ok
$principalId = az identity show -g $rg -n $identity --query principalId -o tsv; Assert-Ok

az role assignment create --assignee-object-id $principalId --assignee-principal-type ServicePrincipal `
  --role "Storage Blob Data Contributor" --scope $saId -o none; Assert-Ok

az identity federated-credential create -g $rg --identity-name $identity -n github-ops-katas-production `
  --issuer "https://token.actions.githubusercontent.com" --subject $subject `
  --audiences "api://AzureADTokenExchange" -o none; Assert-Ok

$url = az storage account show -n $StorageAccount --query primaryEndpoints.web -o tsv; Assert-Ok

"`nAdd these variables to the GitHub environment 'production':"
"AZURE_CLIENT_ID       = $clientId"
"AZURE_TENANT_ID       = $(az account show --query tenantId -o tsv)"
"AZURE_SUBSCRIPTION_ID = $(az account show --query id -o tsv)"
"STORAGE_ACCOUNT       = $StorageAccount"
"SITE_URL              = $url"
