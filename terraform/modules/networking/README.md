# Networking module

Creates a dedicated custom-mode VPC and one regional subnet for the Kambista Cloud Engineer challenge.

## Scope

- Custom-mode VPC; automatic subnet creation is disabled.
- Regional subnet with Private Google Access.
- Separate secondary IPv4 ranges for GKE Pods and Services.
- VPC Flow Logs are configured with sampling set to zero to avoid ingesting flow logs by default.
- No firewall rules, Cloud NAT, Cloud Router, routes, PSC endpoints, or changes to existing networks are created by this module.

## Inputs

| Variable | Description |
|---|---|
| `project_id` | Target Google Cloud project ID |
| `region` | Subnet region |
| `network_name` | New dedicated VPC name |
| `subnetwork_name` | New regional subnet name |
| `primary_ipv4_cidr` | Primary subnet CIDR |
| `pods_ipv4_cidr` | Secondary CIDR for GKE Pods |
| `services_ipv4_cidr` | Secondary CIDR for Kubernetes Services |
| `pods_secondary_range_name` | Pods range name (default: `gke-pods`) |
| `services_secondary_range_name` | Services range name (default: `gke-services`) |

## CIDR safety

CIDRs are deliberately required inputs; this module does not silently select address ranges. Before use, validate that all ranges are non-overlapping with corporate networks, VPN/Interconnect routes, other VPCs, service networking ranges, and the MongoDB Atlas PSC design.

The previously discussed `10.40.0.0/20`, `10.48.0.0/14`, and `10.44.0.0/20` values remain provisional and are not embedded as defaults.

## Example

```hcl
module "networking" {
  source = "../../modules/networking"

  project_id                  = var.project_id
  region                      = var.region
  network_name                = "kambista-challenge-vpc"
  subnetwork_name             = "kambista-challenge-subnet"
  primary_ipv4_cidr           = var.primary_ipv4_cidr
  pods_ipv4_cidr              = var.pods_ipv4_cidr
  services_ipv4_cidr          = var.services_ipv4_cidr
}
```

## Safety and cost

This module only defines resources; it does not create anything until Terraform is initialized and an apply is explicitly approved. Review the complete plan before applying. Do not import, adopt, rename, or delete pre-existing project resources.

No Cloud NAT or paid observability ingestion is enabled here.
