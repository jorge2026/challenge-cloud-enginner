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
