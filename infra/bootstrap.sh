az login --tenant <your-tenant-id>
az account show --query '{name:name, sub:id, tenant:tenantId}' -o table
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

