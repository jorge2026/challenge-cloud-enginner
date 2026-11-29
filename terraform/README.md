# Terraform — Kambista Cloud Challenge

Terraform root configuration for the dedicated challenge environment.

## Current scope

The root module currently composes the networking module only:

- A dedicated custom-mode VPC.
- One regional subnet in `us-central1`.
- Separate secondary ranges for GKE Pods and Services.
- Private Google Access.

No GKE cluster, Artifact Registry, IAM, NAT, PSC endpoint, or DNS zone is provisioned by this configuration yet.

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
    └── networking/
```

## Prerequisites

- Terraform CLI compatible with `versions.tf`.
- Google Cloud CLI authenticated with Application Default Credentials.
- Permission to create the new resources, to be checked before deployment.

## Local validation

From this directory:

```bash
terraform init -backend=false
terraform fmt -check -recursive
terraform validate
```

The Google provider uses Application Default Credentials. Do not commit credentials or state files.

## Network inputs

The three CIDR variables are intentionally required. Values in `terraform.tfvars.example` are illustrative and provisional only. Do not use them until address overlap has been checked against corporate networks, VPN/Interconnect routes, other connected environments, and MongoDB Atlas requirements.

## State management

A remote GCS backend is not configured yet. Local state must remain outside version control. A dedicated state bucket and its cost/security implications require separate approval before adoption.

## Safety controls

- Target project defaults to `manlab02`; verify it before every operation.
- This configuration manages only explicitly declared challenge resources.
- Do not import, modify, or delete pre-existing resources.
- Never run `terraform apply` or `terraform destroy` without explicit approval.
- Review the complete plan and estimated cost before provisioning.

This configuration is code only; it does not mean resources have been created.
