module "networking" {
  source = "./modules/networking"

  project_id         = var.project_id
  region             = var.region
  network_name       = var.network_name
  subnetwork_name    = var.subnetwork_name
  primary_ipv4_cidr  = var.primary_ipv4_cidr
  pods_ipv4_cidr     = var.pods_ipv4_cidr
  services_ipv4_cidr = var.services_ipv4_cidr
}
