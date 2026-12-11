az login --tenant <your-tenant-id>
az account show --query '{name:name, sub:id, tenant:tenantId}' -o table
export ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)
export LOCATION=eastus                      # pick one region and use it everywhere
export SUB_ID=$(az account show --query id -o tsv)
export TENANT_ID=$(az account show --query tenantId -o tsv)
export GH_REPO=NickAz123/nest-dev-api       # match the exact capitalization on GitHub
export TFSTATE_RG=rg-tfstate
export TFSTATE_SA=sttfstate1232313312   # lowercase letters and digits only, 3–24 chars
echo $TFSTATE_SA                            # write this value down; you'll hardcode it in Phase 4

sttfstate1232313312

for p in Microsoft.App Microsoft.OperationalInsights Microsoft.DBforPostgreSQL Microsoft.Storage Microsoft.Consumption; do
  az provider register -n $p
done
az provider show -n Microsoft.App --query registrationState -o tsv

JTU44-C39JS-NJPCC-2AKQS-MMJSX

//Terraform

az group create -n $TFSTATE_RG -l $LOCATION

az storage account create -n $TFSTATE_SA -g $TFSTATE_RG -l $LOCATION \
  --sku Standard_LRS --kind StorageV2 \
  --min-tls-version TLS1_2 --allow-blob-public-access false

az storage account blob-service-properties update \
  --account-name $TFSTATE_SA -g $TFSTATE_RG --enable-versioning true

OIDC ID 4ad29a18-4a6a-466c-89d2-137eed8bba34 ddeb2cb6-9dca-4fcb-9c52-a074d8dd7a8c

#!/usr/bin/env bash
# One-time Azure + GitHub bootstrap for nest-dev-api.
# Creates what Terraform needs before it can run: remote state storage,
# a passwordless (OIDC) identity for GitHub Actions, and the repo secrets.
# Prereqs: `az login --tenant <id>` and `gh auth login` already done.
set -euo pipefail

# ── 0. Config ────────────────────────────────────────────────────────────────
# Sets everything below so you dont have to retype. The script stops on errors.
LOCATION="eastus"
GH_REPO="NickAz123/nest-dev-api"
# Subject prefix exactly as GitHub sends it (taken from the AADSTS700213 error)
GH_SUBJECT_PREFIX="repo:NickAz123@81446472/nest-dev-api@1373693591"

# RG = resource group. Every resource lives in a group. tfstate is a group just for terraforms state storage. SA = storage account. It stores the terraform state in a unique public hostname. Container is a folder inside the storage account (not confused with docker containers)
TFSTATE_RG="rg-tfstate"
TFSTATE_SA="sttfstate1232313312"     # globally unique, lowercase+digits, max 24 chars
TFSTATE_CONTAINER="tfstate"

APP_NAME="gh-nest-dev-api"
SKIP_GITHUB="${SKIP_GITHUB:-0}"     # set SKIP_GITHUB=1 when running in Cloud Shell

az account show >/dev/null 2>&1 || { echo "Run 'az login --tenant <id>' first"; exit 1; }
SUB_ID=$(az account show --query id -o tsv)
TENANT_ID=$(az account show --query tenantId -o tsv)
echo "Subscription: $SUB_ID  Tenant: $TENANT_ID"

# ── 1. Resource providers ────────────────────────────────────────────────────
# This block turns on the services my subscription will use. This inlcudes contianer apps, insights postgresql and consumption alerts and budgets
for p in Microsoft.App Microsoft.OperationalInsights Microsoft.DBforPostgreSQL \
         Microsoft.Storage Microsoft.Consumption; do
  az provider register -n "$p" >/dev/null
done

# ── 2. Terraform state storage ───────────────────────────────────────────────
# Creates the resource group, enforces TLS 1.2, blocks public blob access and keeps versions. Gives you the blob data role. 
az group create -n "$TFSTATE_RG" -l "$LOCATION" >/dev/null

az storage account create -n "$TFSTATE_SA" -g "$TFSTATE_RG" -l "$LOCATION" \
  --sku Standard_LRS --kind StorageV2 \
  --min-tls-version TLS1_2 --allow-blob-public-access false >/dev/null

az storage account blob-service-properties update \
  --account-name "$TFSTATE_SA" -g "$TFSTATE_RG" --enable-versioning true >/dev/null

SA_ID=$(az storage account show -n "$TFSTATE_SA" -g "$TFSTATE_RG" --query id -o tsv)

assign_role() {   # assign_role <object-id> <principal-type> <role> <scope>
  local existing
  existing=$(az role assignment list --assignee "$1" --role "$3" --scope "$4" \
             --query '[0].id' -o tsv)
  if [ -z "$existing" ]; then
    az role assignment create --assignee-object-id "$1" --assignee-principal-type "$2" \
      --role "$3" --scope "$4" >/dev/null
    echo "Assigned $3 to $1"
    return 0
  fi
  return 1
}

USER_OID=$(az ad signed-in-user show --query id -o tsv)
if assign_role "$USER_OID" User "Storage Blob Data Contributor" "$SA_ID"; then
  echo "Waiting 60s for the role to propagate..."; sleep 60
fi

az storage container create -n "$TFSTATE_CONTAINER" \
  --account-name "$TFSTATE_SA" --auth-mode login >/dev/null

# ── 3. GitHub Actions identity (OIDC, no client secret) ──────────────────────
# Creates an Entra App registration and its service principal. Adds three federated credentials, for a push to prod, a pull request and a production job. Then grants contributor on the subscription, and blob data access on the storage account. OIDC means github proves its identity to Azure. Each credential is a trust rule, only tokens from this repo, in this situation. Contributor lets Terraform create app resources.
 
APP_ID=$(az ad app list --display-name "$APP_NAME" --query '[0].appId' -o tsv)
if [ -z "$APP_ID" ]; then
  APP_ID=$(az ad app create --display-name "$APP_NAME" --query appId -o tsv)
fi

SP_OID=$(az ad sp show --id "$APP_ID" --query id -o tsv 2>/dev/null || true)
if [ -z "$SP_OID" ]; then
  az ad sp create --id "$APP_ID" >/dev/null
  SP_OID=$(az ad sp show --id "$APP_ID" --query id -o tsv)
fi

add_fed_cred() {   # add_fed_cred <name> <subject>
  local found
  found=$(az ad app federated-credential list --id "$APP_ID" \
          --query "[?name=='$1'].name" -o tsv)
  if [ -z "$found" ]; then
    az ad app federated-credential create --id "$APP_ID" --parameters \
      "{\"name\":\"$1\",\"issuer\":\"https://token.actions.githubusercontent.com\",\"subject\":\"$2\",\"audiences\":[\"api://AzureADTokenExchange\"]}" >/dev/null
    echo "Created federated credential $1"
  fi
}
add_fed_cred gh-production-branch-id "$GH_SUBJECT_PREFIX:ref:refs/heads/production"
add_fed_cred gh-pull-request-id      "$GH_SUBJECT_PREFIX:pull_request"
add_fed_cred gh-env-production-id    "$GH_SUBJECT_PREFIX:environment:production"

assign_role "$SP_OID" ServicePrincipal Contributor "/subscriptions/$SUB_ID" || true
assign_role "$SP_OID" ServicePrincipal "Storage Blob Data Contributor" "$SA_ID" || true

# ── 4. GitHub secrets and variables ──────────────────────────────────────────
if [ "$SKIP_GITHUB" != "1" ]; then
  gh secret set AZURE_CLIENT_ID       -R "$GH_REPO" --body "$APP_ID"
  gh secret set AZURE_TENANT_ID       -R "$GH_REPO" --body "$TENANT_ID"
  gh secret set AZURE_SUBSCRIPTION_ID -R "$GH_REPO" --body "$SUB_ID"
  gh secret set ALLOWED_IP_CIDR       -R "$GH_REPO" --body "$(curl -s https://api.ipify.org)/32"
  gh variable set GHCR_USERNAME       -R "$GH_REPO" --body "$(gh api user --jq .login)"

  echo "Paste the GHCR read:packages token:"
  gh secret set GHCR_PULL_TOKEN -R "$GH_REPO"
  echo "Paste the email address for budget alerts:"
  gh secret set BUDGET_EMAIL    -R "$GH_REPO"
fi


# ── 5. Summary ───────────────────────────────────────────────────────────────
cat <<EOF

Done.
  Tenant:          $TENANT_ID
  Subscription:    $SUB_ID
  App (client) ID: $APP_ID
  State account:   $TFSTATE_SA   (container: $TFSTATE_CONTAINER)

Still manual (GitHub UI): create the 'production' environment with yourself as
reviewer (Prevent self-review OFF), and add branch protection on 'production'
requiring the 'ci' check.
EOF
