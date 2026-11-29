# Terraform — Kambista Cloud Challenge

Terraform root configuration for the dedicated challenge environment. This repository contains infrastructure definitions only; adding these resources to Terraform does not provision them.

## Current scope

The root module composes four modules:

- `networking`: dedicated custom-mode VPC, regional subnet, secondary ranges for Pods and Services, Private Google Access, Cloud Router, Cloud NAT, and a reserved internal address for the MongoDB Atlas PSC consumer endpoint. The PSC forwarding rule remains disabled until Atlas supplies its GCP service attachment URI.
- `gke-autopilot`: regional GKE Autopilot cluster, private nodes, VPC-native IP allocation, Workload Identity, Gateway API and the managed Secret Manager add-on.
- `artifact-registry`: regional private Docker repository for `quotes-api`, with writer access scoped to the CI service account.
- `identity-security`: Secret Manager secret metadata and workload access, GitHub OIDC Workload Identity Federation, and a restricted GitHub deployer service account.

## Repository layout

```text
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
    └── identity-security/
```

## Required inputs and CIDR approval

The three subnet CIDRs and the GKE control-plane /28 are required inputs. Values in `terraform.tfvars.example` are provisional examples only.

Before creating `terraform.tfvars`, verify non-overlap with corporate networks, VPN/Interconnect routes, peered VPCs, other connected environments and MongoDB Atlas network ranges. The GKE control-plane range must also be unique and valid as a /28.

Do not use the example ranges until approved. Never commit `terraform.tfvars`.

## Secret Manager and GKE workload identity

Terraform creates the Secret Manager secret container `quotes-api-mongo-uri`, but intentionally does not create a secret version or store the MongoDB URI in state.

The GKE Secret Manager add-on is enabled. The Kubernetes ServiceAccount `quotes/quotes-api` uses Workload Identity Federation for GKE and receives `roles/secretmanager.secretAccessor` on this one secret only. The `SecretProviderClass` mounts the `latest` version as a read-only file at `/var/run/secrets/mongodb/MONGO_URI`. The Node.js API reads the URI from that file using `MONGO_URI_FILE`.

After infrastructure is provisioned, an authorized operator must add the MongoDB URI as a Secret Manager version using a protected local file or secure secret-injection process. Do not put the URI in Terraform variables, GitHub repository files, shell command arguments, or Kubernetes manifests.

The managed GKE Secret Manager add-on mounts secrets as files; it does not synchronize them to native Kubernetes Secret objects. This design avoids duplicating the database URI in Kubernetes Secret data.

## GitHub Actions federation

The `identity-security` module creates a Workload Identity Pool and OIDC provider that trust only:

- Repository: `jorge2026/challenge-cloud-enginner`
- Owner immutable ID: `106209826`
- Branch: `feature/kambista-platform`

The GitHub deployer service account receives `roles/container.developer` at project scope and `roles/artifactregistry.writer` only on the challenge Docker repository. No service-account key is created. A GitHub Actions workflow and its repository variables are a separate next step; the trust configuration alone does not execute CI/CD.

## Network and GKE design

- GKE Autopilot is regional in `us-central1`.
- Worker nodes use private IP addresses; the Kubernetes control-plane endpoint remains reachable through its public endpoint. Restrict administrative access through IAM and authorized access procedures before deployment.
- Cloud NAT provides outbound connectivity for private workloads. It is a billable resource and is independent of PSC; private Atlas traffic uses the PSC endpoint, not NAT.
- Gateway API is enabled on the cluster. The Kubernetes GatewayClass `gke-l7-global-external-managed` provisions the Google Cloud external Application Load Balancer; do not create a second independent load balancer in front of it.
- Cloud Armor is a challenge bonus and should be attached to the GKE Gateway backend through the supported GKE policy resource if implemented.
- MongoDB Atlas itself is not provisioned by Terraform. For the selected GCP `us-central1` Atlas deployment, first create/identify the Atlas cluster and configure its GCP private endpoint in Atlas. Atlas supplies the service attachment URI; pass that URI through `psc_service_attachment` only after confirming it belongs to the intended Atlas project, GCP region and endpoint. Terraform then creates the regional consumer forwarding rule in the challenge VPC using the reserved internal endpoint IP. The PSC endpoint and Atlas cluster must be in compatible regions. Do not use the AWS `us-east-1` service attachment for this GCP PSC design.
- The reserved PSC endpoint address is created in the challenge subnet. The forwarding rule is conditional: with `psc_service_attachment = null`, Terraform reserves the internal address but does not create a PSC connection. DNS/private hostname configuration and Atlas connection-string validation remain separate follow-up tasks.

## Prerequisites

- Terraform CLI compatible with `versions.tf`.
- Google Cloud CLI authenticated with Application Default Credentials.
- Permissions to create the declared resources.
- Required Google APIs enabled, including Compute Engine, Kubernetes Engine, Artifact Registry, IAM, IAM Credentials, Secret Manager, Logging and Monitoring.

## Local validation

From this directory:

```bash
terraform init -backend=false
terraform fmt -check -recursive
terraform validate
```

These commands validate local configuration and provider schemas; they do not create cloud resources.

For Kubernetes manifests:

```bash
kubectl kustomize ../k8s/base
```

This renders manifests locally and does not contact a cluster.

## State management

A remote GCS backend is not configured yet. Local state must remain outside version control. A dedicated state bucket and its cost/security implications require separate approval before adoption.

## Cost and safety controls

- Target project defaults to `manlab02`; verify it before every operation.
- Cloud NAT, GKE Autopilot, external Gateway/Load Balancer, public IP resources, Artifact Registry storage, Secret Manager operations and logs can incur charges.
- The USD 30 target is a design constraint, not a guaranteed cost estimate. A continuously running regional GKE + external Load Balancer + NAT may exceed it.
- No pre-existing resources are imported, modified or deleted.
- Never run `terraform apply` or `terraform destroy` without explicit approval.
- Review the complete plan, billing access and cost estimate before provisioning.

This configuration is code only; it does not mean resources have been created.
