variable "project_id" {
  description = "Google Cloud project ID."
  type        = string
}

variable "gateway_ip_name" {
  description = "Global static IPv4 address name for the GKE Gateway."
  type        = string
  default     = "kambista-challenge-gateway-ip"
}

variable "certificate_name" {
  description = "Google-managed global SSL certificate name for the GKE Gateway."
  type        = string
  default     = "kambista-challenge-gateway-cert"
}
