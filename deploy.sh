#!/bin/bash
set -e

# ---- Config ----
RESOURCE_GROUP="az104-containers-rg"
LOCATION="francecentral"
ACR_NAME="sadiaaz104acr"
ACI_NAME="az104-aci"
ACA_ENV_NAME="az104-aca-env"
ACA_APP_NAME="az104-aca"
IMAGE_NAME="az104-container-app"
IMAGE_TAG="v1"

# ---- One-time resource provider registration (only needed once per subscription) ----
echo "Registering required resource providers..."
az provider register --namespace Microsoft.ContainerRegistry
az provider register --namespace Microsoft.ContainerInstance
az provider register --namespace Microsoft.App
az provider register --namespace Microsoft.OperationalInsights --wait

# ---- Resource Group ----
echo "Creating resource group..."
az group create --name $RESOURCE_GROUP --location $LOCATION

# ---- Azure Container Registry ----
echo "Creating Azure Container Registry..."
az acr create \
  --resource-group $RESOURCE_GROUP \
  --name $ACR_NAME \
  --sku Basic \
  --location $LOCATION \
  --admin-enabled true

# ---- Build and push the image (must run from a folder with Dockerfile, index.js, package.json) ----
echo "Building and pushing container image..."
az acr login --name $ACR_NAME
docker build --platform linux/amd64 -t $IMAGE_NAME .
docker tag $IMAGE_NAME $ACR_NAME.azurecr.io/$IMAGE_NAME:$IMAGE_TAG
docker push $ACR_NAME.azurecr.io/$IMAGE_NAME:$IMAGE_TAG

# ---- Get ACR credentials ----
ACR_SERVER=$(az acr show --name $ACR_NAME --query loginServer --output tsv)
ACR_USERNAME=$(az acr credential show --name $ACR_NAME --query username --output tsv)
ACR_PASSWORD=$(az acr credential show --name $ACR_NAME --query "passwords[0].value" --output tsv)

# ---- Azure Container Instances (ACI) ----
echo "Deploying to Azure Container Instances..."
az container create \
  --resource-group $RESOURCE_GROUP \
  --name $ACI_NAME \
  --image $ACR_SERVER/$IMAGE_NAME:$IMAGE_TAG \
  --registry-login-server $ACR_SERVER \
  --registry-username $ACR_USERNAME \
  --registry-password $ACR_PASSWORD \
  --cpu 1 \
  --memory 1 \
  --ports 8080 \
  --dns-name-label sadia-az104-aci \
  --os-type Linux \
  --location $LOCATION

# ---- Azure Container Apps (ACA) environment ----
echo "Creating Container Apps environment..."
az containerapp env create \
  --name $ACA_ENV_NAME \
  --resource-group $RESOURCE_GROUP \
  --location $LOCATION

# ---- Azure Container Apps (ACA) app, with sizing + scaling ----
echo "Deploying to Azure Container Apps..."
az containerapp create \
  --name $ACA_APP_NAME \
  --resource-group $RESOURCE_GROUP \
  --environment $ACA_ENV_NAME \
  --image $ACR_SERVER/$IMAGE_NAME:$IMAGE_TAG \
  --registry-server $ACR_SERVER \
  --registry-username $ACR_USERNAME \
  --registry-password $ACR_PASSWORD \
  --target-port 8080 \
  --ingress external \
  --cpu 0.5 \
  --memory 1.0Gi \
  --min-replicas 1 \
  --max-replicas 3

echo "Deployment complete!"
echo "ACI URL: http://$(az container show --resource-group $RESOURCE_GROUP --name $ACI_NAME --query ipAddress.fqdn --output tsv):8080"
echo "ACA URL: https://$(az containerapp show --name $ACA_APP_NAME --resource-group $RESOURCE_GROUP --query properties.configuration.ingress.fqdn --output tsv)"
