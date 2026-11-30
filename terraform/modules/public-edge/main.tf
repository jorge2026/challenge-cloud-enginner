resource "google_compute_global_address" "gateway" {
  project      = var.project_id
  name         = var.gateway_ip_name
  address_type = "EXTERNAL"
  ip_version   = "IPV4"
  network_tier = "PREMIUM"
}

locals {
  gateway_hostname = "${google_compute_global_address.gateway.address}.sslip.io"
}

resource "google_compute_managed_ssl_certificate" "gateway" {
  project = var.project_id
  name    = var.certificate_name

  managed {
    domains = [local.gateway_hostname]
  }
}
