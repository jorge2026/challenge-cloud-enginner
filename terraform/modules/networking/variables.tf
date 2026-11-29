variable "project_id" {
  description = "Google Cloud project ID where the dedicated challenge network will be created."
  type        = string

  validation {
    condition     = length(trimspace(var.project_id)) > 0
    error_message = "project_id must not be empty."
  }
}

variable "region" {
  description = "Google Cloud region for the challenge subnet."
  type        = string
}

variable "network_name" {
  description = "Name of the dedicated custom-mode VPC."
  type        = string
}

variable "subnetwork_name" {
  description = "Name of the regional subnet dedicated to the challenge."
  type        = string
}

variable "primary_ipv4_cidr" {
  description = "Primary IPv4 CIDR for the regional subnet. Must not overlap with connected networks."
  type        = string
}

variable "pods_ipv4_cidr" {
  description = "Secondary IPv4 CIDR allocated to GKE Pods."
  type        = string
}

variable "services_ipv4_cidr" {
  description = "Secondary IPv4 CIDR allocated to Kubernetes Services."
  type        = string
}

variable "pods_secondary_range_name" {
  description = "Name of the subnet secondary range for GKE Pods."
  type        = string
  default     = "gke-pods"
}

variable "services_secondary_range_name" {
  description = "Name of the subnet secondary range for Kubernetes Services."
  type        = string
  default     = "gke-services"
}

variable "psc_endpoint_name" {
  description = "Name of the regional Private Service Connect consumer endpoint."
  type        = string
  default     = "atlas-psc-endpoint"
}

variable "psc_endpoint_address_name" {
  description = "Name of the reserved internal address for the Atlas PSC endpoint."
  type        = string
  default     = "atlas-psc-ip"
}

variable "psc_service_attachment" {
  description = "MongoDB Atlas GCP service attachment URI. Leave null until Atlas provides it."
  type        = string
  default     = null
  nullable    = true
}
