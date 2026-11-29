variable "project_id" {
  description = "Google Cloud project ID dedicated to this challenge."
  type        = string
  default     = "manlab02"
}

variable "region" {
  description = "Google Cloud region for challenge resources."
  type        = string
  default     = "us-central1"
}

variable "network_name" {
  description = "Name of the dedicated challenge VPC."
  type        = string
  default     = "kambista-challenge-vpc"
}

variable "subnetwork_name" {
  description = "Name of the dedicated regional subnet."
  type        = string
  default     = "kambista-challenge-subnet"
}

variable "primary_ipv4_cidr" {
  description = "Primary subnet CIDR. Must be approved after checking all connected networks."
  type        = string
}

variable "pods_ipv4_cidr" {
  description = "Secondary subnet CIDR for GKE Pods. Must be approved before use."
  type        = string
}

variable "services_ipv4_cidr" {
  description = "Secondary subnet CIDR for Kubernetes Services. Must be approved before use."
  type        = string
}

variable "cluster_name" {
  description = "Name of the regional GKE Autopilot cluster."
  type        = string
  default     = "kambista-gke-autopilot"
}

variable "master_ipv4_cidr" {
  description = "Dedicated /28 GKE control-plane range; must be approved after overlap checks."
  type        = string
}
