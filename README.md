# Azure Containers: ACR, Container Instances & Container Apps

A hands-on Azure containers project built while studying for the Microsoft AZ-104 (Azure Administrator Associate) certification. This project builds a Docker image, pushes it to a private Azure Container Registry, then deploys the same image two different ways, Azure Container Instances (ACI) and Azure Container Apps (ACA), to directly compare the two container hosting models covered by the exam.

## Overview

This project covers all four official AZ-104 container objectives:

- Create and manage an Azure Container Registry
- Provision a container using Azure Container Instances
- Provision a container using Azure Container Apps
- Manage sizing and scaling for containers (both ACI and ACA)

Note: Azure Kubernetes Service (AKS) is intentionally out of scope, it isn't part of the AZ-104 exam.

## Architecture

Local Mac (Docker) → Dockerfile → docker build → docker push
|
Azure Container Registry (ACR)
|
-----------------------------------------
| |
Azure Container Instances (ACI) Azure Container Apps (ACA)
1 vCPU / 1 GB, single instance 0.5 vCPU / 1 GB per replica
public IP + DNS label, port 8080 external ingress, HTTPS
no autoscaling min 1 / max 3 replicas, HTTP autoscale

## Prerequisites

- Azure account (Azure for Students)
- Azure CLI, logged in (`az login`)
- Docker Desktop installed and running
- `containerapp` Azure CLI extension (`az extension add --name containerapp`)

## Project Structure

| File/Folder | Purpose |
|---|---|
| `Dockerfile` | Defines how the app image is built |
| `index.js` / `package.json` | The containerized Node.js app |
| `deploy.sh` | Provisions ACR, ACI, and ACA, builds and pushes the image |
| `cleanup.sh` | Deletes all Azure resources |
| `screenshots/` | Proof-of-work screenshots |

## How to Deploy

```bash
git clone https://github.com/YOUR-USERNAME/azure-containers-project.git
cd azure-containers-project
az login
./deploy.sh
```

## Screenshots

mkdir screenshots

mv ~/Desktop/"Screenshot 2026-08-24 at 11.10.38.png" screenshots/local-container-test.png
mv ~/Desktop/"Screenshot 2026-08-24 at 11.50.59.png" screenshots/aci-live-page.png
mv ~/Desktop/"Screenshot 2026-08-24 at 12.14.04.png" screenshots/aca-live-page.png
mv ~/Desktop/"Screenshot 2026-08-24 at 12.20.06.png" screenshots/aca-replica-scaleout.png

## ACI vs ACA: What This Project Actually Demonstrated

Running the identical image on both platforms made the practical difference obvious rather than theoretical:

**Azure Container Instances** is the simple, direct option, one container, one public IP/DNS name, manually sized (1 vCPU / 1 GB), no built-in scaling. Good for one-off jobs, batch tasks, or quick tests.

**Azure Container Apps** is the managed, scaling-first option: automatic HTTPS out of the box, sized per replica (0.5 vCPU / 1 GB each, since it's designed to run many small replicas rather than one large one), and real autoscaling configured with `--min-replicas 1 --max-replicas 3`.

The scaling behavior itself turned out to be the most interesting part. A load test with `hey` (150 concurrent connections) was run against both this project's App Service (from a previous project) and this Container App. App Service's CPU-percentage autoscale rule (Azure Monitor-based, averaged over a 5-minute window) took several minutes to react. Azure Container Apps' default HTTP concurrency rule scaled from 1 to 3 replicas within seconds, because it evaluates concurrent requests every 15 seconds with zero scale-up stabilization delay, and its default threshold is just 10 concurrent requests per replica, 150 concurrent connections instantly blew past that on the very first evaluation cycle. This is a real, exam-relevant contrast: Azure Monitor metric-based autoscale (slower, smoothed) vs. KEDA-based event-driven scaling (near-instant, burst-friendly).

## Troubleshooting / Lessons Learned

- **Resource provider registration:** first-time use of `Microsoft.ContainerRegistry`, `Microsoft.ContainerInstance`, `Microsoft.App`, and `Microsoft.OperationalInsights` all required explicit registration (`az provider register`) before their respective resources could be created, a one-time step per subscription that's easy to forget about until you hit the error.
- **Apple Silicon architecture mismatch:** building the Docker image on an M-series Mac defaults to ARM64, but Azure Container Instances requires `linux/amd64`. Fixed by rebuilding with `docker build --platform linux/amd64`.

## Cleanup

```bash
./cleanup.sh
```

## Skills Demonstrated (AZ-104 objectives)

- Create and manage an Azure Container Registry
- Provision a container using Azure Container Instances, with explicit CPU/memory sizing
- Provision a container using Azure Container Apps, with sizing and min/max replica scaling
- Compare and explain the scaling behavior differences between Azure Monitor-based and KEDA-based autoscaling

## Author

Sadia — built while studying for AZ-104, Microsoft Azure Administrator Associate.
