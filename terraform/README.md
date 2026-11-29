# Terraform — Kambista Cloud Challenge

Terraform root configuration for the dedicated challenge environment. This repository contains infrastructure definitions only; adding these resources to Terraform does not provision them.

## Current scope

The root module composes three modules:

- `networking`: dedicated custom-mode VPC, regional subnet, secondary ranges for Pods and Services, Private Google Access, Cloud Router and Cloud NAT for private workload egress.
- `gke-autopilot`: regional GKE Autopilot cluster, private nodes, VPC-native IP allocation, Workload Identity, Gateway API and Regular release channel.
- `artifact-registry`: regional private Docker repository for `quotes-api`.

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
    └── artifact-registry/
```

## Required inputs and CIDR approval

The three subnet CIDRs and the GKE control-plane /28 are required inputs. Values in `terraform.tfvars.example` are provisional examples only.

Before creating `terraform.tfvars`, verify non-overlap with corporate networks, VPN/Interconnect routes, peered VPCs, other connected environments and MongoDB Atlas network ranges. The GKE control-plane range must also be unique and valid as a /28.

Do not use the example ranges until approved. Never commit `terraform.tfvars`.

## Network and GKE design

- GKE Autopilot is regional in `us-central1`.
- Worker nodes use private IP addresses; the Kubernetes control-plane endpoint remains reachable through its public endpoint. Restrict administrative access through IAM and authorized access procedures before deployment.
- Cloud NAT provides outbound connectivity for private workloads. It is a billable resource.
- Gateway API is enabled on the cluster. The Kubernetes GatewayClass `gke-l7-global-external-managed` provisions the Google Cloud external Application Load Balancer; do not create a second independent load balancer in front of it.
- Cloud Armor is a challenge bonus and should be attached to the GKE Gateway backend through the supported GKE policy resource if implemented.
- MongoDB Atlas PSC is a separate integration and is not provisioned by the current Terraform modules.

## Prererequisites

- Terraform CLI compatible with `versions.tf`.
- Google Cloud CLI authenticated with Application Default Credentials.
- Permissions to create the declared resources.
- Required Google APIs enabled, including Compute Engine, Kubernetes Engine, Artifact Registry, IAM, Network Services, Logging and Monitoring.

## Local validation

From this directory:

```bash
terraform init -backend=false
terraform fmt -check -recursive
terraform validate
```

These commands validate local configuration and provider schemas; they do not create cloud resources.

## State management

A remote GCS backend is not configured yet. Local state must remain outside version control. A dedicated state bucket and its cost/security implications require separate approval before adoption.

## Cost and safety controls

- Target project defaults to `manlab02`; verify it before every operation.
- Cloud NAT, GKE Autopilot, external Gateway/Load Balancer, public IP resources, Artifact Registry storage and logs can incur charges.
- The USD 30 target is a design constraint, not a guaranteed cost estimate. A continuously running regional GKE + external Load Balancer + NAT may exceed it.
- No pre-existing resources are imported, modified or deleted.
- Never run `terraform apply` or `terraform destroy` without explicit approval.
- Review the complete plan, billing access and cost estimate before provisioning.

This configuration is code only; it does not mean resources have been created.
