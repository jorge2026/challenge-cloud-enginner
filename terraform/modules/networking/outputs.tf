output "network_id" {
  description = "Fully-qualified ID of the dedicated VPC."
  value       = google_compute_network.this.id
}

output "network_name" {
  description = "Name of the dedicated VPC."
  value       = google_compute_network.this.name
}

output "network_self_link" {
  description = "Self link of the dedicated VPC."
  value       = google_compute_network.this.self_link
}

output "subnetwork_id" {
  description = "Fully-qualified ID of the regional subnet."
  value       = google_compute_subnetwork.this.id
}

output "subnetwork_name" {
  description = "Name of the regional subnet."
  value       = google_compute_subnetwork.this.name
}

output "subnetwork_self_link" {
  description = "Self link of the regional subnet."
  value       = google_compute_subnetwork.this.self_link
}

output "pods_secondary_range_name" {
  description = "Name of the GKE Pods secondary range."
  value       = var.pods_secondary_range_name
}

output "services_secondary_range_name" {
  description = "Name of the Kubernetes Services secondary range."
  value       = var.services_secondary_range_name
}

output "atlas_psc_endpoint_ip" {
  description = "Reserved internal IP for the MongoDB Atlas PSC endpoint."
  value       = try(google_compute_address.atlas_psc[0].address, null)
}

output "atlas_psc_forwarding_rule_name" {
  description = "PSC consumer forwarding rule name, null until Atlas service attachment is supplied."
  value       = try(google_compute_forwarding_rule.atlas_psc[0].name, null)
}
