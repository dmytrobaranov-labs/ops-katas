# Block 2 Lab — Terraform, Azure DevOps & Docker Compose on Azure VM

Nov 27, 2026 · Dmytro Baranov

**Status:** `AI-generated · To verify`

## Goal and setup

In about 5 hours you build a small production-like platform the way many .NET product teams on Azure run it today: Terraform creates a Linux VM with its network and secrets, Docker Compose runs the app behind Traefik with Keycloak and Postgres, and an Azure DevOps pipeline deploys it. Then you add monitoring and cost controls, break it five ways and fix it. This mirrors a typical railway-tech DevOps stack (Azure VMs, Docker Compose, Traefik, Keycloak, Postgres, Terraform, Azure DevOps).

| Part | Where | Time |
| --- | --- | --- |
| A. Terraform: network, VM, Key Vault, identity | Azure | 75 min |
| B. Docker Compose: app + Postgres + Traefik + Keycloak | Azure VM | 60 min |
| C. Azure DevOps pipeline | Azure DevOps | 60 min |
| D. Monitoring and FinOps | Azure | 45 min |
| E. Break-and-fix drills | Azure VM | 45 min |
| Self-check questions | — | 15 min |

**Install first (Windows):**

```powershell
winget install --source winget Hashicorp.Terraform
winget install --source winget Microsoft.AzureCLI
winget install --source winget Git.Git
```

Open a new terminal, then check: `terraform version`, `az version`, `git --version`, `ssh -V` (OpenSSH ships with Windows). Docker is only needed on the VM, not locally.

**Accounts:** an Azure subscription (your free one is enough) and a free Azure DevOps organization at dev.azure.com with one project, `ops-lab`. A new organization may need a free parallel-job grant for Microsoft-hosted agents; if the first run says "No hosted parallelism", request it (form linked in Sources) or use a self-hosted agent on the VM (C6).

**Cost safety:** keep the $5 budget from Block 1. Everything lives in one resource group `rg-ops-lab`, except the Terraform state account in `rg-tfstate`. The VM is `Standard_B2s` (about $1 per day if left on); Part D adds a nightly auto-shutdown. At the end run `terraform destroy` and delete `rg-tfstate`.

**Work folder:** create `ops-lab` with subfolders `infra/` (Terraform), `app/` (Compose files) and `.azdo/` (pipeline). Later it can live in `ops-katas/azure/block2-terraform-compose`.

**Windows PowerShell:** commands are written for bash. Run Azure CLI and Terraform commands in PowerShell as they are; commands meant for the VM run inside the `ssh` session.

## Part A — Terraform: network, VM, Key Vault and identity (75 min)

Outcome: one `terraform apply` creates a VNet, an NSG, an Ubuntu VM with Docker and a managed identity, and a Key Vault holding generated passwords; the state lives remotely in Azure Storage.

**A1. Remote state (one-time, by hand).** State must exist before Terraform can use it, so this part is created with the CLI. Pick a globally unique account name (lowercase letters and digits, 3–24 chars):

```bash
az login
az account show --query "{sub:id, name:name}" -o table
az group create -n rg-tfstate -l westeurope
az storage account create -n sttfstatedima01 -g rg-tfstate -l westeurope --sku Standard_LRS --min-tls-version TLS1_2 --allow-blob-public-access false
az storage container create -n tfstate --account-name sttfstatedima01 --auth-mode login
```

If the last command says you lack permissions, give yourself the Storage Blob Data Contributor role on the account, or drop `--auth-mode login` to use the account key.

**A2. Your public IP** (SSH will be open to it only):

```bash
curl -s https://api.ipify.org
```

**A3. Save as `infra/providers.tf`:**

```hcl
terraform {
  required_version = ">= 1.6"
  required_providers {
    azurerm = { source = "hashicorp/azurerm", version = "~> 4.0" }
    random  = { source = "hashicorp/random",  version = "~> 3.6" }
  }
  backend "azurerm" {
    resource_group_name  = "rg-tfstate"
    storage_account_name = "sttfstatedima01"
    container_name       = "tfstate"
    key                  = "ops-lab.tfstate"
  }
}

provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}
```

**A4. Save as `infra/variables.tf`:**

```hcl
variable "subscription_id"    { type = string }
variable "admin_ip"           { type = string }        # your IP from A2
variable "ssh_public_key"     { type = string }        # content of id_ed25519.pub
variable "kv_secret_officers" { type = list(string) }  # object IDs allowed to write secrets
variable "location"           { default = "westeurope" }
variable "prefix"             { default = "opslab" }
variable "vm_size"            { default = "Standard_B2s" }

locals {
  tags = { project = "ops-lab", owner = "dima", env = "lab", costcenter = "learning" }
}
```

The SSH key and the list of secret writers are variables, not `file()` or "whoever runs Terraform", so the same code gives the same plan on your laptop and in the pipeline (Part C).

No SSH key yet? Run `ssh-keygen -t ed25519` and accept the defaults. Your Entra object ID for the secret writers list: az ad signed-in-user show --query id -o tsv

**A5. Save as `infra/main.tf`:**

```hcl
resource "random_string" "suffix" {
  length  = 5
  upper   = false
  special = false
}

resource "azurerm_resource_group" "rg" {
  name     = "rg-ops-lab"
  location = var.location
  tags     = local.tags
}

resource "azurerm_virtual_network" "vnet" {
  name                = "vnet-${var.prefix}"
  address_space       = ["10.20.0.0/16"]
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  tags                = local.tags
}

resource "azurerm_subnet" "app" {
  name                 = "snet-app"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.20.1.0/24"]
}

resource "azurerm_network_security_group" "app" {
  name                = "nsg-app"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  tags                = local.tags

  security_rule {
    name                       = "ssh-from-admin"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = "${var.admin_ip}/32"
    destination_address_prefix = "*"
  }
  security_rule {
    name                       = "web"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_ranges    = ["80", "443"]
    source_address_prefix      = "Internet"
    destination_address_prefix = "*"
  }
}

resource "azurerm_subnet_network_security_group_association" "app" {
  subnet_id                 = azurerm_subnet.app.id
  network_security_group_id = azurerm_network_security_group.app.id
}

resource "azurerm_public_ip" "vm" {
  name                = "pip-${var.prefix}"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  allocation_method   = "Static"
  sku                 = "Standard"
  domain_name_label   = "${var.prefix}-${random_string.suffix.result}"
  tags                = local.tags
}

resource "azurerm_network_interface" "vm" {
  name                = "nic-${var.prefix}"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  tags                = local.tags

  ip_configuration {
    name                          = "ipconfig1"
    subnet_id                     = azurerm_subnet.app.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.vm.id
  }
}

resource "azurerm_linux_virtual_machine" "vm" {
  name                  = "vm-${var.prefix}"
  location              = azurerm_resource_group.rg.location
  resource_group_name   = azurerm_resource_group.rg.name
  size                  = var.vm_size
  admin_username        = "azureuser"
  network_interface_ids = [azurerm_network_interface.vm.id]
  custom_data           = base64encode(file("${path.module}/cloud-init.yaml"))
  tags                  = local.tags

  admin_ssh_key {
    username   = "azureuser"
    public_key = var.ssh_public_key
  }
  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
    disk_size_gb         = 30
  }
  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }
  identity {
    type = "SystemAssigned"
  }
}
```

**A6. Save as `infra/cloud-init.yaml`** (runs once at first boot):

```yaml
#cloud-config
package_update: true
packages:
  - docker.io
  - docker-compose-v2
  - jq
runcmd:
  - systemctl enable --now docker
  - usermod -aG docker azureuser
  - mkdir -p /opt/app && chown azureuser:azureuser /opt/app
  - curl -sL https://aka.ms/InstallAzureCLIDeb | bash
```

The Azure CLI on the VM is used in Part C to pull images from ACR with the VM identity. Changing `custom_data` later replaces the VM, so it is installed now.

**A7. Save as `infra/keyvault.tf`:**

```hcl
data "azurerm_client_config" "current" {}

resource "azurerm_key_vault" "kv" {
  name                       = "kv-${var.prefix}-${random_string.suffix.result}"
  location                   = azurerm_resource_group.rg.location
  resource_group_name        = azurerm_resource_group.rg.name
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  sku_name                   = "standard"
  enable_rbac_authorization  = true
  purge_protection_enabled   = false
  soft_delete_retention_days = 7
  tags                       = local.tags
}

# You (and later the pipeline) can write secrets; the VM identity can only read them
resource "azurerm_role_assignment" "officers" {
  for_each             = toset(var.kv_secret_officers)
  scope                = azurerm_key_vault.kv.id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = each.value
}

resource "azurerm_role_assignment" "vm_kv" {
  scope                = azurerm_key_vault.kv.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_linux_virtual_machine.vm.identity[0].principal_id
}

resource "random_password" "postgres" {
  length  = 24
  special = false
}

resource "random_password" "keycloak" {
  length  = 24
  special = false
}

resource "azurerm_key_vault_secret" "postgres" {
  name         = "postgres-password"
  value        = random_password.postgres.result
  key_vault_id = azurerm_key_vault.kv.id
  depends_on   = [azurerm_role_assignment.officers]
}

resource "azurerm_key_vault_secret" "keycloak" {
  name         = "keycloak-admin-password"
  value        = random_password.keycloak.result
  key_vault_id = azurerm_key_vault.kv.id
  depends_on   = [azurerm_role_assignment.officers]
}
```

If a newer provider version warns that `enable_rbac_authorization` is deprecated, rename it to `rbac_authorization_enabled`.

**A8. Save as `infra/outputs.tf`:**

```hcl
output "fqdn"      { value = azurerm_public_ip.vm.fqdn }
output "public_ip" { value = azurerm_public_ip.vm.ip_address }
output "ssh"       { value = "ssh azureuser@${azurerm_public_ip.vm.ip_address}" }
output "key_vault" { value = azurerm_key_vault.kv.name }
```

**A9. Plan and apply.** Create `infra/terraform.tfvars` (add it to `.gitignore`):

```hcl
subscription_id    = "<your subscription id>"
admin_ip           = "<your IP from A2>"
ssh_public_key     = "ssh-ed25519 AAAA... you@pc"
kv_secret_officers = ["<your object id>"]
```

```bash
cd infra
terraform init
terraform fmt
terraform validate
terraform plan -out tfplan
terraform apply tfplan
```

Read the plan before applying: about 14 resources to add, 0 to change, 0 to destroy. If a secret fails with 403, the role assignment has not propagated yet: wait a minute and run `terraform apply` again.

**A10. Check the VM and the managed identity.** SSH in with the `ssh` output, wait for cloud-init, then read a secret with no credentials at all:

```bash
cloud-init status --wait
docker version && docker compose version

KV=<key_vault output>
TOKEN=$(curl -s -H Metadata:true "http://169.254.169.254/metadata/identity/oauth2/token?api-version=2018-02-01&resource=https://vault.azure.net" | jq -r .access_token)
curl -s -H "Authorization: Bearer $TOKEN" "https://$KV.vault.azure.net/secrets/postgres-password?api-version=7.4" | jq -r .value
```

If `docker` says permission denied, log out and back in: the group change applies to new sessions.

**Interview points**

- Remote state gives locking (a blob lease) and a single source of truth; local state on a laptop breaks as soon as two people or a pipeline run Terraform.
- State holds every attribute in plain text, including `random_password` results. Protect the state account like a secret store.
- `plan -out` + `apply tfplan` applies exactly what was reviewed. A pipeline should do the same.
- Managed identity + RBAC on Key Vault means no secret is stored on the VM or in the repo to reach other secrets.

## Part B — Docker Compose: app, Postgres, Traefik and Keycloak (60 min)

Outcome: four containers on the VM behind Traefik with HTTPS, Keycloak storing its data in Postgres, passwords pulled from Key Vault at deploy time, and everything back up on its own after a reboot.

**B1. Secrets into `.env` from Key Vault.** Save as `app/fetch-secrets.sh`:

```bash
#!/usr/bin/env bash
# Usage: ./fetch-secrets.sh <key-vault-name> <fqdn>
set -euo pipefail
KV=$1; FQDN=$2
TOKEN=$(curl -s -H Metadata:true \
  "http://169.254.169.254/metadata/identity/oauth2/token?api-version=2018-02-01&resource=https://vault.azure.net" | jq -r .access_token)
get() { curl -sf -H "Authorization: Bearer $TOKEN" "https://$KV.vault.azure.net/secrets/$1?api-version=7.4" | jq -r .value; }
umask 077
cat > /opt/app/.env <<EOF
FQDN=$FQDN
POSTGRES_PASSWORD=$(get postgres-password)
KC_ADMIN_PASSWORD=$(get keycloak-admin-password)
EOF
echo ".env written"
```

**B2. Save as `app/docker-compose.yml`:**

```yaml
name: opslab

services:
  traefik:
    image: traefik:v3.1
    restart: unless-stopped
    command:
      - --providers.docker=true
      - --providers.docker.exposedbydefault=false
      - --entrypoints.web.address=:80
      - --entrypoints.websecure.address=:443
      - --entrypoints.web.http.redirections.entrypoint.to=websecure
      - --certificatesresolvers.le.acme.httpchallenge=true
      - --certificatesresolvers.le.acme.httpchallenge.entrypoint=web
      - --certificatesresolvers.le.acme.email=you@example.com
      - --certificatesresolvers.le.acme.storage=/letsencrypt/acme.json
      - --accesslog=true
    ports:
      - "80:80"
      - "443:443"
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock:ro
      - letsencrypt:/letsencrypt

  app:
    image: ${APP_IMAGE:-traefik/whoami:latest}
    restart: unless-stopped
    labels:
      - traefik.enable=true
      - traefik.http.routers.app.rule=Host(`${FQDN}`)
      - traefik.http.routers.app.entrypoints=websecure
      - traefik.http.routers.app.tls.certresolver=le
      - traefik.http.services.app.loadbalancer.server.port=${APP_PORT:-80}

  postgres:
    image: postgres:16
    restart: unless-stopped
    environment:
      POSTGRES_DB: keycloak
      POSTGRES_USER: keycloak
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD}
    volumes:
      - pgdata:/var/lib/postgresql/data
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U keycloak -d keycloak"]
      interval: 10s
      timeout: 5s
      retries: 5

  keycloak:
    image: quay.io/keycloak/keycloak:26.0
    restart: unless-stopped
    command: start
    depends_on:
      postgres:
        condition: service_healthy
    environment:
      KC_DB: postgres
      KC_DB_URL: jdbc:postgresql://postgres:5432/keycloak
      KC_DB_USERNAME: keycloak
      KC_DB_PASSWORD: ${POSTGRES_PASSWORD}
      KC_HOSTNAME: https://${FQDN}/auth
      KC_HTTP_ENABLED: "true"
      KC_HTTP_RELATIVE_PATH: /auth
      KC_PROXY_HEADERS: xforwarded
      KC_HEALTH_ENABLED: "true"
      KC_BOOTSTRAP_ADMIN_USERNAME: admin
      KC_BOOTSTRAP_ADMIN_PASSWORD: ${KC_ADMIN_PASSWORD}
    labels:
      - traefik.enable=true
      - traefik.http.routers.kc.rule=Host(`${FQDN}`) && PathPrefix(`/auth`)
      - traefik.http.routers.kc.entrypoints=websecure
      - traefik.http.routers.kc.tls.certresolver=le
      - traefik.http.services.kc.loadbalancer.server.port=8080

volumes:
  letsencrypt:
  pgdata:
```

Put your real email in the ACME line. Both routers share one host name; Traefik sends `/auth` to Keycloak because a longer rule gets a higher priority by default.

**B3. Copy and start.** From your machine (`infra` outputs give the IP, FQDN and vault name):

```bash
scp app/docker-compose.yml app/fetch-secrets.sh azureuser@<public_ip>:/opt/app/
ssh azureuser@<public_ip>

cd /opt/app
chmod +x fetch-secrets.sh
./fetch-secrets.sh <key_vault> <fqdn>
docker compose up -d
docker compose ps
```

Keycloak needs 30–90 seconds on a B2s. Then open `https://<fqdn>/` (whoami echoes your request headers, including `X-Forwarded-*` from Traefik) and `https://<fqdn>/auth/admin` (log in as `admin` with the password from Key Vault).

If the browser shows a certificate warning, Let's Encrypt has not issued yet or refused: run `docker compose logs traefik | grep -i acme`. The lab still works with `curl -k`.

**B4. Day-to-day commands to know by heart:**

| Need | Command |
| --- | --- |
| What is running, health, ports | `docker compose ps` |
| Follow logs of one service | `docker compose logs -f --tail=100 keycloak` |
| Shell inside a container | `docker compose exec postgres psql -U keycloak` |
| CPU and memory per container | `docker stats --no-stream` |
| Disk used by images, volumes, logs | `docker system df` |
| Apply a changed compose file or image | `docker compose pull && docker compose up -d` |
| Restart one service | `docker compose restart app` |

**B5. Reboot test.** Run `sudo reboot`, reconnect after a minute and check `docker compose ps`: all four should be running again thanks to `restart: unless-stopped` and the enabled Docker service.

**Interview points**

- `depends_on` with `service_healthy` only orders startup. It does not restart Keycloak if Postgres dies later; the app must retry its own connections.
- Mounting `docker.sock` into Traefik, even read-only, gives it control of Docker on the host, effectively root. In production use a socket proxy or a file provider.
- Data lives in named volumes. `docker compose down` keeps them; `down -v` deletes them, including the Keycloak database.
- Secrets reach the VM at deploy time through the managed identity. `.env` is mode 600 and never goes into Git.

## Part C — Azure DevOps pipeline: plan, approve, build, deploy (60 min)

Outcome: a push to `main` runs Terraform plan, waits for your approval, applies, builds a .NET image into ACR and deploys it to the VM, with no passwords or keys stored in Azure DevOps.

The pipeline has four stages. Plan and Build run on Microsoft-hosted agents; Deploy runs on a self-hosted agent installed on the VM, so SSH stays closed to everyone but you.

1. **Plan** — `terraform plan`, plan file saved as an artifact
2. **Apply** — waits for approval on environment `lab-infra`, then applies that exact plan
3. **Build** — builds the .NET image and pushes it to ACR, tagged with the build ID
4. **Deploy** — on the VM: pull secrets, pull image, `docker compose up -d`, smoke test

**C1. Container registry.** Save as `infra/acr.tf`, then run `terraform apply` locally once:

```hcl
resource "azurerm_container_registry" "acr" {
  name                = "acr${var.prefix}${random_string.suffix.result}"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  sku                 = "Basic"
  admin_enabled       = false
  tags                = local.tags
}

resource "azurerm_role_assignment" "vm_acr" {
  scope                = azurerm_container_registry.acr.id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_linux_virtual_machine.vm.identity[0].principal_id
}

output "acr_name" { value = azurerm_container_registry.acr.name }
```

ACR Basic costs about $0.17 per day; it goes away with `terraform destroy`.

**C2. A small .NET app.** In the repo root:

```bash
dotnet new web -n HelloOps -o app/src
```

Replace `app/src/Program.cs`:

```csharp
var builder = WebApplication.CreateBuilder(args);
var app = builder.Build();
var version = Environment.GetEnvironmentVariable("APP_VERSION") ?? "dev";

app.MapGet("/", () => Results.Ok(new { service = "helloops", version, host = Environment.MachineName, utc = DateTime.UtcNow }));
app.MapGet("/healthz", () => Results.Ok("healthy"));

app.Run();
```

Save as `app/src/Dockerfile` (and add a `.dockerignore` with `bin/` and `obj/`):

```dockerfile
FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build
WORKDIR /src
COPY *.csproj ./
RUN dotnet restore
COPY . .
RUN dotnet publish -c Release -o /out --no-restore

FROM mcr.microsoft.com/dotnet/aspnet:10.0
WORKDIR /app
COPY --from=build /out .
ARG APP_VERSION=dev
ENV APP_VERSION=$APP_VERSION
EXPOSE 8080
ENTRYPOINT ["dotnet", "HelloOps.dll"]
```

**C3. Push the repo to Azure Repos.** Commit `infra/` (with `.terraform.lock.hcl`, without `terraform.tfvars`, `tfplan` and `.terraform/`), `app/` and `.azdo/`, then push to the `ops-lab` repo in your Azure DevOps project.

**C4. Service connection and its rights.**

1. Project settings → Service connections → New → Azure Resource Manager → Workload identity federation (automatic), scope: your subscription, name `azure-lab`. This creates an Entra app with no secret: the pipeline gets short-lived OIDC tokens.
2. Terraform creates role assignments, which Contributor cannot do. Lab shortcut: in the subscription's Access control (IAM) give that app the **Role Based Access Control Administrator** role as well. In production, scope it to the resource group and add a condition limiting which roles it may assign.
3. Find the app's object ID (`az ad sp show --id <client id from the connection> --query id -o tsv`) and add it to `kv_secret_officers`, otherwise the pipeline gets 403 writing Key Vault secrets.
4. Pipelines → Environments: create `lab-infra` (add an Approvals check with yourself) and `lab-vm`.

**C5. Self-hosted agent on the VM.** Organization settings → Agent pools → Add pool → Self-hosted, name `vm-pool`. Create a PAT with scope Agent Pools (Read & manage), valid 7 days. Copy the Linux agent download link from the pool's New agent dialog. On the VM:

```bash
mkdir ~/agent && cd ~/agent
curl -sSLo agent.tar.gz <download link>
tar xzf agent.tar.gz
./config.sh --unattended --url https://dev.azure.com/<org> --auth pat --token <PAT> --pool vm-pool --agent vm-opslab --acceptTeeEula
sudo ./svc.sh install azureuser
sudo ./svc.sh start
```

The agent only connects out over HTTPS: no inbound port. It runs as `azureuser`, which is in the `docker` group. If Terraform ever replaces the VM, the agent goes with it and must be registered again.

**C6. Pipeline variables.** Pipelines → your pipeline → Edit → Variables. Plain values, take them from `terraform output`:

| Variable | Example |
| --- | --- |
| SUBSCRIPTION\_ID | your subscription ID |
| ADMIN\_IP | your IP |
| SSH\_PUBLIC\_KEY | content of id\_ed25519.pub |
| KV\_OFFICERS | `["<your object id>","<pipeline app object id>"]` |
| ACR\_NAME | `acropslab1a2b3` |
| KV\_NAME | `kv-opslab-1a2b3` |
| FQDN | `opslab-1a2b3.westeurope.cloudapp.azure.com` |

**C7. Save as `.azdo/pipeline.yml`** and create the pipeline from it (Pipelines → New → Azure Repos Git → Existing YAML file):

```yaml
trigger:
  branches:
    include: [main]

variables:
  TF_VERSION: '1.9.8'
  IMAGE: '$(ACR_NAME).azurecr.io/helloops:$(Build.BuildId)'

stages:
- stage: Plan
  jobs:
  - job: plan
    pool: { vmImage: ubuntu-latest }
    steps:
    - template: tf-install.yml
    - task: AzureCLI@2
      displayName: terraform plan
      inputs:
        azureSubscription: azure-lab
        scriptType: bash
        scriptLocation: inlineScript
        addSpnToEnvironment: true
        inlineScript: |
          set -euo pipefail
          export ARM_CLIENT_ID=$servicePrincipalId ARM_TENANT_ID=$tenantId ARM_OIDC_TOKEN=$idToken ARM_USE_OIDC=true
          cd infra
          terraform init -input=false
          terraform plan -input=false -out tfplan
      env:
        ARM_SUBSCRIPTION_ID: $(SUBSCRIPTION_ID)
        TF_VAR_subscription_id: $(SUBSCRIPTION_ID)
        TF_VAR_admin_ip: $(ADMIN_IP)
        TF_VAR_ssh_public_key: $(SSH_PUBLIC_KEY)
        TF_VAR_kv_secret_officers: $(KV_OFFICERS)
    - publish: infra/tfplan
      artifact: tfplan

- stage: Apply
  dependsOn: Plan
  jobs:
  - deployment: apply
    environment: lab-infra
    pool: { vmImage: ubuntu-latest }
    strategy:
      runOnce:
        deploy:
          steps:
          - checkout: self
          - template: tf-install.yml
          - task: AzureCLI@2
            displayName: terraform apply
            inputs:
              azureSubscription: azure-lab
              scriptType: bash
              scriptLocation: inlineScript
              addSpnToEnvironment: true
              inlineScript: |
                set -euo pipefail
                export ARM_CLIENT_ID=$servicePrincipalId ARM_TENANT_ID=$tenantId ARM_OIDC_TOKEN=$idToken ARM_USE_OIDC=true
                cd infra
                terraform init -input=false
                terraform apply -input=false $(Pipeline.Workspace)/tfplan/tfplan
            env:
              ARM_SUBSCRIPTION_ID: $(SUBSCRIPTION_ID)

- stage: Build
  dependsOn: Apply
  jobs:
  - job: image
    pool: { vmImage: ubuntu-latest }
    steps:
    - task: AzureCLI@2
      displayName: build and push image
      inputs:
        azureSubscription: azure-lab
        scriptType: bash
        scriptLocation: inlineScript
        inlineScript: |
          set -euo pipefail
          az acr login --name $(ACR_NAME)
          docker build --build-arg APP_VERSION=$(Build.BuildId) -t $(IMAGE) app/src
          docker push $(IMAGE)

- stage: Deploy
  dependsOn: Build
  jobs:
  - deployment: vm
    environment: lab-vm
    pool: vm-pool
    strategy:
      runOnce:
        deploy:
          steps:
          - checkout: self
          - bash: |
              set -euo pipefail
              cp app/docker-compose.yml app/fetch-secrets.sh /opt/app/
              cd /opt/app
              chmod +x fetch-secrets.sh
              ./fetch-secrets.sh $(KV_NAME) $(FQDN)
              echo "APP_IMAGE=$(IMAGE)" >> .env
              echo "APP_PORT=8080" >> .env
              az login --identity --output none
              az acr login --name $(ACR_NAME)
              docker compose pull app
              docker compose up -d
              for i in $(seq 1 20); do
                curl -fsk --resolve $(FQDN):443:127.0.0.1 https://$(FQDN)/healthz && exit 0
                sleep 3
              done
              docker compose logs --tail=50 app
              exit 1
            displayName: deploy and smoke test
```

Save as `.azdo/tf-install.yml` (a step template, so the version is pinned in one place):

```yaml
steps:
- bash: |
    set -euo pipefail
    curl -sSLo /tmp/tf.zip https://releases.hashicorp.com/terraform/$(TF_VERSION)/terraform_$(TF_VERSION)_linux_amd64.zip
    unzip -o -q /tmp/tf.zip -d $(Agent.ToolsDirectory)/tf
    echo "##vso[task.prependpath]$(Agent.ToolsDirectory)/tf"
  displayName: install terraform $(TF_VERSION)
```

**C8. Run it.** Push a change to `Program.cs` (for example add a field), approve the Apply stage when it asks, and open `https://<fqdn>/`: `version` shows the new build ID. The first run may ask you to permit the pipeline to use `vm-pool`, the environments and the service connection: click Permit.

If the first run fails with "No hosted parallelism has been purchased or granted", request the free grant (Sources) or temporarily set `pool: vm-pool` on every stage.

**Interview points**

- Workload identity federation: Azure DevOps exchanges a short-lived OIDC token for an Entra token. No client secret exists to leak or rotate.
- Plan and apply are separate stages with an approval between them, and apply uses the saved plan, so what runs is what was approved. The plan artifact contains secrets in plain text, so keep artifact access tight.
- Tag images with the build ID, never only `latest`: rollback is redeploying the previous tag.
- A self-hosted agent inside the network replaces opening SSH to the internet. The trade-off: you patch and secure that agent yourself.

## Part D — Monitoring and FinOps (45 min)

Outcome: VM metrics and syslog flow into Log Analytics, two alerts email you (high CPU, VM silent), the VM shuts down every night, and you can show where every cent of the lab goes.

**D1. Save as `infra/monitoring.tf`** and add `variable "alert_email" { type = string }` to `variables.tf`. Put the value in `terraform.tfvars`, create a pipeline variable `ALERT_EMAIL`, and add `TF_VAR_alert_email: $(ALERT_EMAIL)` to the Plan step's `env` (pipeline variables reach scripts as upper-case names, so each `TF_VAR_` must be mapped explicitly):

```hcl
resource "azurerm_log_analytics_workspace" "law" {
  name                = "law-${var.prefix}"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  sku                 = "PerGB2018"
  retention_in_days   = 30
  daily_quota_gb      = 0.5   # hard cap on ingestion cost
  tags                = local.tags
}

resource "azurerm_virtual_machine_extension" "ama" {
  name                       = "AzureMonitorLinuxAgent"
  virtual_machine_id         = azurerm_linux_virtual_machine.vm.id
  publisher                  = "Microsoft.Azure.Monitor"
  type                       = "AzureMonitorLinuxAgent"
  type_handler_version       = "1.0"
  auto_upgrade_minor_version = true
  automatic_upgrade_enabled  = true
}

resource "azurerm_monitor_data_collection_rule" "vm" {
  name                = "dcr-${var.prefix}"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  destinations {
    log_analytics {
      name                  = "law"
      workspace_resource_id = azurerm_log_analytics_workspace.law.id
    }
  }
  data_flow {
    streams      = ["Microsoft-Perf", "Microsoft-Syslog"]
    destinations = ["law"]
  }
  data_sources {
    performance_counter {
      name                          = "perf"
      streams                       = ["Microsoft-Perf"]
      sampling_frequency_in_seconds = 60
      counter_specifiers = [
        "Processor(*)\\% Processor Time",
        "Memory(*)\\% Used Memory",
        "Logical Disk(*)\\% Used Space",
      ]
    }
    syslog {
      name           = "syslog"
      streams        = ["Microsoft-Syslog"]
      facility_names = ["daemon", "syslog", "kern"]
      log_levels     = ["Warning", "Error", "Critical", "Alert", "Emergency"]
    }
  }
}

resource "azurerm_monitor_data_collection_rule_association" "vm" {
  name                    = "dcra-${var.prefix}"
  target_resource_id      = azurerm_linux_virtual_machine.vm.id
  data_collection_rule_id = azurerm_monitor_data_collection_rule.vm.id
}

resource "azurerm_monitor_action_group" "me" {
  name                = "ag-${var.prefix}"
  resource_group_name = azurerm_resource_group.rg.name
  short_name          = "opslab"
  email_receiver {
    name          = "me"
    email_address = var.alert_email
  }
}

resource "azurerm_monitor_metric_alert" "cpu" {
  name                = "vm-cpu-high"
  resource_group_name = azurerm_resource_group.rg.name
  scopes              = [azurerm_linux_virtual_machine.vm.id]
  severity            = 2
  frequency           = "PT1M"
  window_size         = "PT5M"
  criteria {
    metric_namespace = "Microsoft.Compute/virtualMachines"
    metric_name      = "Percentage CPU"
    aggregation      = "Average"
    operator         = "GreaterThan"
    threshold        = 80
  }
  action { action_group_id = azurerm_monitor_action_group.me.id }
}

resource "azurerm_monitor_scheduled_query_rules_alert_v2" "heartbeat" {
  name                 = "vm-heartbeat-missing"
  resource_group_name  = azurerm_resource_group.rg.name
  location             = azurerm_resource_group.rg.location
  scopes               = [azurerm_log_analytics_workspace.law.id]
  severity             = 1
  evaluation_frequency = "PT5M"
  window_duration      = "PT10M"
  criteria {
    query                   = "Heartbeat | where Computer == \"vm-${var.prefix}\""
    time_aggregation_method = "Count"
    operator                = "LessThan"
    threshold               = 1
  }
  action { action_groups = [azurerm_monitor_action_group.me.id] }
}

resource "azurerm_dev_test_global_vm_shutdown_schedule" "nightly" {
  virtual_machine_id    = azurerm_linux_virtual_machine.vm.id
  location              = azurerm_resource_group.rg.location
  enabled               = true
  daily_recurrence_time = "2200"
  timezone              = "FLE Standard Time"   # Kyiv
  notification_settings { enabled = false }
}
```

Apply through the pipeline (push and approve) or locally. Data shows up in 5–15 minutes. The heartbeat alert will also fire after the nightly shutdown: that is expected and leads to an interview point below.

**D2. KQL to run in the workspace (Logs):**

```kusto
// Is the VM alive and reporting?
Heartbeat
| summarize LastSeen = max(TimeGenerated) by Computer

// CPU and memory over the last 3 hours
Perf
| where TimeGenerated > ago(3h)
| where CounterName in ("% Processor Time", "% Used Memory")
| summarize avg(CounterValue) by bin(TimeGenerated, 5m), CounterName
| render timechart

// Disk filling up
Perf
| where CounterName == "% Used Space"
| summarize Used = max(CounterValue) by InstanceName
| order by Used desc

// Warnings and errors from system services (Docker daemon included)
Syslog
| where TimeGenerated > ago(24h)
| summarize count() by ProcessName, SeverityLevel
| order by count_ desc

// What the workspace costs you: ingested GB per table
Usage
| where TimeGenerated > ago(7d)
| summarize GB = sum(Quantity) / 1024 by DataType
| order by GB desc
```

Container stdout logs stay on the VM (`docker compose logs`). Shipping them too needs the `journald` log driver or a collector such as Fluent Bit; mention it as the next step rather than building it here.

**D3. FinOps.** Run Cost Management → Cost analysis, group by tag `project`, then by resource. Then go through the levers you would use on a real project:

| Lever | What it saves | When to use |
| --- | --- | --- |
| Auto-shutdown + deallocate | compute hours outside working time (about 60% for dev/test) | dev and test VMs; shutting down from inside the OS does not stop billing, only deallocation does |
| Right-sizing (Advisor, CPU/memory history) | oversized VMs | after 2–4 weeks of metrics; B-series only for low average load, they run on CPU credits |
| Reservations or savings plan | up to about 40–70% vs pay-as-you-go | steady 24/7 production load for 1 or 3 years |
| Spot VMs | up to about 90% | interruptible work: CI agents, batch |
| Log Analytics retention and daily cap | ingestion and retention charges | noisy tables found with the `Usage` query |
| Tags + budgets + alerts | nothing directly; makes spend visible and owned | always, enforced with Azure Policy |
| Orphan cleanup | unattached disks, public IPs, old snapshots | monthly review |

The percentages are typical ranges from Azure pricing pages; check current numbers before quoting them in an interview.

**Interview points**

- Metrics (fast, numeric, cheap) drive alerts on symptoms; logs (KQL) explain causes. Alert on what the user feels first: site down, errors, latency.
- A heartbeat alert during planned shutdown is noise. Fix it with an alert processing rule that suppresses alerts during the maintenance window, not by deleting the alert.
- FinOps is visibility (tags, cost analysis), optimization (the levers above) and ownership (budgets per team). Cost is a metric like latency.
- A stopped but not deallocated VM still costs compute; a deallocated VM still costs its disks and a static public IP.

## Part E — Break-and-fix drills (45 min)

Outcome: you can find the cause of the six most common failures of this kind of platform in under five minutes each, starting from the symptom only. Do at least four; each one ends with the platform healthy again.

**The triage routine for a Compose-on-VM platform.** Same order every time:

1. Outside in: `curl -kI https://<fqdn>/` — status code, certificate, timing. 404 and 502 come from Traefik, a timeout means the network or the VM.
2. `docker compose ps` — which container is down, restarting or unhealthy.
3. `docker compose logs --tail=100 <service>` — the failing service first, then Traefik's access log.
4. The host: `df -h`, `free -m`, `docker stats --no-stream`, `journalctl -u docker --since "30 min ago"`.
5. Azure: NSG rules, role assignments, Activity log (who changed what), then `terraform plan` to see drift.

**E1. Drift: someone "fixed" the NSG by hand.** In the portal, add an inbound rule allowing TCP 3389 from Any to `nsg-app`. Run `terraform plan`: it shows the NSG updated in place, removing your rule. Decide: revert by applying (the code is the truth) or, if the change was right, add it to the code and apply. `terraform plan -refresh-only` shows only what changed outside Terraform.

**E2. State lock.** Start `terraform apply` and, before answering yes, run `terraform plan` in a second terminal: `Error acquiring the state lock` with a lock ID and who holds it. Normal fix: wait. If the holder crashed (a cancelled pipeline), and only after checking nobody is running: `terraform force-unlock <LOCK_ID>`. Cancel the first apply.

**E3. Traefik returns 404 or 502.** Two variants:

- In `.env` set `APP_PORT=80` (the .NET app listens on 8080) and run `docker compose up -d app`. Result: **502 Bad Gateway** — the router matched, the backend did not answer.
- Restore the port, then remove the `traefik.enable=true` label from `app` and re-apply. Result: **404** — no router matched at all.

Diagnose with `docker compose logs traefik`, `docker inspect opslab-app-1 --format '{{json .Config.Labels}}'`, and from inside the network: `docker compose exec traefik wget -qO- http://app:8080/healthz`. Restore the file from Git and redeploy.

**E4. Keycloak crash-loops after a password change.** In `/opt/app/.env` change `POSTGRES_PASSWORD` to any other value and run `docker compose up -d`. Both containers are recreated with the new password, but Keycloak keeps restarting: `docker compose logs keycloak | grep -i password` shows `password authentication failed for user "keycloak"`. Cause: Postgres reads `POSTGRES_PASSWORD` only when it initializes an empty data volume; the existing volume keeps the old password. Fix: run `./fetch-secrets.sh` again and `docker compose up -d`. A real rotation needs `ALTER USER keycloak WITH PASSWORD '...'` inside Postgres in the same change.

**E5. Disk full.** Run `sudo fallocate -l 20G /opt/fill.img`. Then try `docker compose pull`, and watch Postgres and Keycloak logs for write errors. Diagnose: `df -h`, `sudo du -sh /var/lib/docker/* /opt/* | sort -h`, `docker system df`. Also run the disk KQL query from D2. Fix: `sudo rm /opt/fill.img`; long term, rotate container logs in `/etc/docker/daemon.json` and restart Docker:

```json
{ "log-driver": "json-file", "log-opts": { "max-size": "10m", "max-file": "3" } }
```

**E6. Managed identity gets 403.** In the portal, Key Vault → Access control (IAM) → remove the VM's "Key Vault Secrets User" assignment. Run `./fetch-secrets.sh` on the VM: it fails (`curl -f` gets 403). Get the real message by calling the secret URL without `-f`: `Forbidden` / `ForbiddenByRbac`. `terraform plan` shows the role assignment to be created again; apply. New role assignments can take a few minutes to take effect.

**Cheat sheet**

| Symptom | Where to look | Usual cause | First fix |
| --- | --- | --- | --- |
| 404 from Traefik | Traefik logs, container labels | no router: label missing, Host rule typo | fix labels, redeploy |
| 502 Bad Gateway | Traefik logs, `wget` from Traefik to app | wrong backend port, app not listening or crashed | fix port, check app logs |
| Container restarting | `docker compose logs <svc>` | bad config or secret, dependency down | fix `.env`, check dependency |
| DB auth failed after change | DB client logs | volume keeps the old password | restore secret or `ALTER USER` |
| Writes fail, pulls fail | `df -h`, `docker system df` | logs, images, stray files | free space, log rotation |
| 403 from Key Vault or ACR | response body, IAM blade | role assignment missing or not yet propagated | restore via Terraform, wait |
| `terraform plan` shows changes nobody made | plan output, Activity log | manual change (drift) | apply, or codify the change |
| State lock error | lock info in the error | another run active or crashed | wait, then `force-unlock` |
| Timeout, no HTTP answer | NSG, VM status, `ss -tlnp` on VM | NSG rule, VM deallocated, Traefik down | fix rule, start VM |

## Self-check questions (15 min)

Answer each one out loud in English, in 30–60 seconds, without notes. Tick it when you can.

- [ ] Why keep Terraform state remotely? What does the backend give you besides storage?
- [ ] What is in a Terraform state file, and how do you protect it?
- [ ] Someone changed a resource in the portal. How do you detect it, and how do you decide whether to revert or codify it?
- [ ] A pipeline fails with "Error acquiring the state lock". What do you do, and when is `force-unlock` safe?
- [ ] Why `plan -out` and then `apply` of that file in a pipeline, with an approval in between?
- [ ] How does the pipeline authenticate to Azure without a stored secret? What is workload identity federation?
- [ ] How does the VM read Key Vault secrets without any credentials on disk?
- [ ] Contributor cannot create role assignments. What role does a Terraform pipeline need, and how would you limit it?
- [ ] Traefik returns 502 for one service and 404 for another. What does each mean, and where do you look?
- [ ] Why does Keycloak fail to connect to Postgres after you changed `POSTGRES_PASSWORD`? How do you rotate a database password properly?
- [ ] What does `depends_on` with `service_healthy` guarantee in Compose, and what does it not?
- [ ] Why is mounting `docker.sock` into a container a security risk? What are the alternatives?
- [ ] The VM disk is 95% full. Walk me through finding what filled it and preventing it next time.
- [ ] Metrics vs logs in Azure Monitor: what do you alert on with each? Write a KQL query for "VM not reporting".
- [ ] Our Azure bill grew 30% last month. How do you find out why, and what levers do you have?
- [ ] Stopped vs deallocated VM: what do you pay for in each case?
- [ ] Why use a self-hosted agent here instead of opening SSH to Microsoft-hosted agents? What does it cost you?
- [ ] This platform runs Compose on VMs today and moves to Linux containers later. What would you change first, and what would make you choose AKS or Container Apps?

## Official documentation

These links were not checked when the lab was written (the workspace had no web access). Open each before relying on it; if one moved, search its title on the vendor's site.

**Terraform and Azure (Part A)**

| Topic | Link |
| --- | --- |
| azurerm backend (remote state, locking, OIDC) | [Backend: azurerm](https://developer.hashicorp.com/terraform/language/backend/azurerm) |
| Store state in Azure Storage | [Store Terraform state in Azure Storage](https://learn.microsoft.com/en-us/azure/developer/terraform/store-state-in-azure-storage) |
| Linux VM resource | [azurerm\_linux\_virtual\_machine](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/linux_virtual_machine) |
| force-unlock | [terraform force-unlock](https://developer.hashicorp.com/terraform/cli/commands/force-unlock) |
| Managed identity token from a VM | [Use managed identities on a VM to acquire an access token](https://learn.microsoft.com/en-us/entra/identity/managed-identities-azure-resources/how-to-use-vm-token) |
| Key Vault RBAC roles | [Azure RBAC for Key Vault](https://learn.microsoft.com/en-us/azure/key-vault/general/rbac-guide) |

**Compose, Traefik, Keycloak (Part B)**

| Topic | Link |
| --- | --- |
| Traefik Docker provider and labels | [Traefik Docker provider](https://doc.traefik.io/traefik/providers/docker/) |
| Let's Encrypt in Traefik | [Traefik ACME](https://doc.traefik.io/traefik/https/acme/) |
| Keycloak behind a reverse proxy | [Keycloak: configuring a reverse proxy](https://www.keycloak.org/server/reverseproxy) |
| Keycloak hostname settings | [Keycloak: configuring the hostname](https://www.keycloak.org/server/hostname) |
| Startup order and healthchecks | [Compose: control startup order](https://docs.docker.com/compose/how-tos/startup-order/) |
| Postgres image, init-only variables | [postgres on Docker Hub](https://hub.docker.com/_/postgres) |
| Log rotation | [JSON file logging driver](https://docs.docker.com/engine/logging/drivers/json-file/) |

**Azure DevOps and ACR (Part C)**

| Topic | Link |
| --- | --- |
| Service connection with workload identity federation | [Connect to Azure with an ARM service connection](https://learn.microsoft.com/en-us/azure/devops/pipelines/library/connect-to-azure) |
| Self-hosted Linux agent | [Self-hosted Linux agents](https://learn.microsoft.com/en-us/azure/devops/pipelines/agents/linux-agent) |
| Approvals on environments | [Approvals and checks](https://learn.microsoft.com/en-us/azure/devops/pipelines/process/approvals) |
| Free hosted parallelism | [Configure and pay for parallel jobs](https://learn.microsoft.com/en-us/azure/devops/pipelines/licensing/concurrent-jobs) |
| ACR pull with managed identity | [Use a managed identity to access ACR](https://learn.microsoft.com/en-us/azure/container-registry/container-registry-authentication-managed-identity) |

**Monitoring and FinOps (Part D)**

| Topic | Link |
| --- | --- |
| Azure Monitor Agent | [Manage Azure Monitor Agent](https://learn.microsoft.com/en-us/azure/azure-monitor/agents/azure-monitor-agent-manage) |
| Data collection rules | [Data collection rules overview](https://learn.microsoft.com/en-us/azure/azure-monitor/essentials/data-collection-rule-overview) |
| Suppress alerts in maintenance windows | [Alert processing rules](https://learn.microsoft.com/en-us/azure/azure-monitor/alerts/alerts-processing-rules) |
| Budgets | [Create and manage budgets](https://learn.microsoft.com/en-us/azure/cost-management-billing/costs/tutorial-acm-create-budgets) |
| FinOps on Azure | [FinOps overview](https://learn.microsoft.com/en-us/azure/cost-management-billing/finops/overview-finops) |

**Clean up when done**

```bash
cd infra
terraform destroy
az group delete -n rg-tfstate --yes
```

In Azure DevOps, remove the `vm-pool` agent (it is gone with the VM) and revoke the PAT. Check Cost Management the next day.
