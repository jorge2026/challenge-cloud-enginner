resource "google_artifact_registry_repository" "this" {
  project       = var.project_id
  location      = var.region
  repository_id = var.repository_id
  description   = "Docker images for the Kambista Cloud Engineer challenge."
  format        = "DOCKER"

  labels = {
    application = "kambista-challenge"
    managed_by  = "terraform"
    environment = "challenge"
  }
}
