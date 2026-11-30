# Terraform — Kambista Cloud Challenge

Terraform root configuration for the dedicated challenge environment. This repository contains infrastructure definitions only; adding these resources to Terraform does not provision them.

## Current scope

The root module composes six modules:

- networking: dedicated custom-mode VPC, regional subnet, secondary ranges for Pods and Services, Private Google Access, Cloud Router, Cloud NAT, and a reserved internal address for the MongoDB Atlas PSC consumer endpoint. The PSC forwarding rule remains disabled until Atlas supplies its GCP service attachment URI.
- gke-autopilot: regional GKE Autopilot cluster, private nodes, VPC-native IP allocation, Workload Identity, Gateway API and the managed Secret Manager add-on.
- artifact-registry: regional private Docker repository for quotes-api, with writer access scoped to the CI service account.
- identity-security: Secret Manager secret metadata and workload access, GitHub OIDC Workload Identity Federation, and a restricted GitHub deployer service account.
- monitoring: Cloud Monitoring dashboard for CPU, memory and container restarts, plus an alert policy for repeated restarts in the quotes namespace.
- public-edge: global static IPv4 address and Google-managed Compute Engine SSL certificate for the GKE external Gateway. The hostname is derived from the IP using sslip.io.

## Repository layout

~~~text
terraform/
├── versions.tf
├── providers.tf
├── main.tf
├── variables.tf
├── outputs.tf
├── terraform.tfvars.example
└── modules/
    ├── networking/
    ├── gke-autopilot/
    ├── artifact-registry/
    ├── identity-security/
    ├── monitoring/
    └── public-edge/
~~~

## Required inputs and CIDR approval

The three subnet CIDRs and the GKE control-plane /28 are required inputs. Values in terraform.tfvars.example are provisional examples only.

Before creating terraform.tfvars, approve the addressing for the new standalone VPC and confirm that no peering or hybrid connectivity will introduce overlapping routes. The GKE control-plane range must be a unique valid /28.

Do not use the example ranges until approved. Never commit terraform.tfvars.

## Secret Manager and GKE workload identity

Terraform creates the Secret Manager secret container quotes-api-mongo-uri, but intentionally does not create a secret version or store the MongoDB URI in state.

The GKE Secret Manager add-on is enabled. The Kubernetes ServiceAccount quotes/quotes-api uses GKE Workload Identity and receives roles/secretmanager.secretAccessor on this one secret only. The SecretProviderClass mounts the latest version as a read-only file at /var/run/secrets/mongodb/MONGO_URI. The Node.js API reads the URI from this file using MONGO_URI_FILE.

After infrastructure is provisioned, an authorized operator must add the MongoDB URI as a Secret Manager version using a protected local file. Do not put the URI in Terraform variables, GitHub repository files, shell command arguments, or Kubernetes manifests.

## GitHub Actions federation

The identity-security module creates a Workload Identity Pool and OIDC provider that trust only:

- Repository: jorge2026/challenge-cloud-enginner
- Owner immutable ID: 106209826
- Branch: feature/kambista-platform

The GitHub deployer service account receives roles/container.developer at project scope and roles/artifactregistry.writer only on the challenge Docker repository. No service-account key is created.

The workflow in .github/workflows/deploy.yml validates and builds the app on pushes to the configured branch. Publishing and deployment are gated by the repository variable DEPLOY_ENABLED=true. Set this variable only after infrastructure, WIF, Secret Manager, PSC and GKE are ready. Set PUBLIC_URL to the verified HTTPS URL to enable the public smoke test.

## Network and GKE design

- GKE Autopilot is regional in us-central1.
- Worker nodes use private IP addresses; the Kubernetes control-plane endpoint remains reachable through its public endpoint. Restrict administrative access through IAM and authorized access procedures before deployment.
- Cloud NAT provides outbound connectivity for private workloads. It is billable and independent of PSC; private Atlas traffic uses the PSC endpoint, not NAT.
- Gateway API is enabled on the cluster. The GatewayClass gke-l7-global-external-managed provisions the Google Cloud external Application Load Balancer.
- Terraform reserves the global Gateway IP and creates a Google-managed Compute Engine SSL certificate for the derived sslip.io hostname. The Gateway manifest references the certificate using networking.gke.io/pre-shared-certs and the named static address. HTTP is redirected to HTTPS.
- Wait for the certificate to become ACTIVE and Gateway to become PROGRAMMED before publishing the URL. The current code is a deployment definition, not proof of an issued certificate.
- MongoDB Atlas itself is not provisioned by Terraform. The selected design requires an Atlas cluster in GCP us-central1 (or a compatible region) and a GCP PSC service attachment. An existing AWS us-east-1 Atlas deployment cannot supply the GCP service attachment for this design.
- The reserved PSC endpoint address is created in the challenge subnet. The forwarding rule is conditional: with psc_service_attachment = null, Terraform does not create the PSC connection. DNS/private hostname configuration and Atlas connection-string validation remain separate tasks.

## Monitoring

The monitoring module provisions a Cloud Monitoring dashboard with CPU, memory and restart charts, plus an alert policy for repeated container restarts in namespace quotes. These resources do not produce workload time series until GKE workloads are deployed and emitting metrics. Configure a notification channel and verify delivery before calling alerting operational.

## Prerequisites

- Terraform CLI compatible with versions.tf.
- Google Cloud CLI authenticated with Application Default Credentials.
- Permissions to create the declared resources.
- Required Google APIs enabled, including Compute Engine, Kubernetes Engine, Artifact Registry, IAM, IAM Credentials, Secret Manager, Logging and Monitoring.

## Local validation

From this directory:

~~~bash
terraform init -backend=false
terraform fmt -check -recursive
terraform validate
~~~

From the repository root, render Kubernetes manifests:

~~~bash
kubectl kustomize k8s/base
~~~

These commands validate local configuration and render manifests; they do not create cloud resources.

## State management

A remote GCS backend is not configured yet. Local state must remain outside version control. A dedicated state bucket and its cost/security implications require separate approval before adoption.

## Cost and safety controls

- Target project defaults to manlab02; verify it before every operation.
- Cloud NAT, GKE Autopilot, external Gateway/Load Balancer, global IP, managed certificate, PSC, Artifact Registry storage, Secret Manager operations, dashboards, alerting and logs can incur charges.
- The challenge mentions USD 300 in promotional credits for eligible new accounts. The internal FinOps document sets a more conservative USD 30 target for the challenge horizon. Confirm billing access, remaining credits and a cost estimate before provisioning.
- No pre-existing resources are imported, modified or deleted.
- Never run terraform apply or terraform destroy without reviewing the complete plan and receiving explicit approval.

This configuration is code only; it does not mean resources have been created.
