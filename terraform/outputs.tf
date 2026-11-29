output "network_name" {
  description = "Name of the dedicated challenge VPC."
  value       = module.networking.network_name
}

output "network_self_link" {
  description = "Self link of the dedicated challenge VPC."
  value       = module.networking.network_self_link
}

output "subnetwork_name" {
  description = "Name of the regional challenge subnet."
  value       = module.networking.subnetwork_name
}

output "subnetwork_self_link" {
  description = "Self link of the regional challenge subnet."
  value       = module.networking.subnetwork_self_link
}

output "gke_cluster_name" {
  description = "Name of the GKE Autopilot cluster."
  value       = module.gke_autopilot.cluster_name
}

output "gke_cluster_location" {
  description = "Region of the GKE Autopilot cluster."
  value       = module.gke_autopilot.cluster_location
}

output "artifact_registry_url" {
  description = "Docker repository URL for challenge images."
  value       = module.artifact_registry.docker_repository_url
}
