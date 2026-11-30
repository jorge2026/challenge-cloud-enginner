resource "google_artifact_registry_repository" "this" {
  project       = var.project_id
  location      = var.region
  repository_id = var.repository_id
  description   = "Docker images for the quotes-api application."
  format        = "DOCKER"

  labels = {
    application = "quotes-api"
    managed_by  = "terraform"
    environment = "dev"
  }
}

resource "google_artifact_registry_repository_iam_member" "github_actions_writer" {
  project    = var.project_id
  location   = google_artifact_registry_repository.this.location
  repository = google_artifact_registry_repository.this.name
  role       = "roles/artifactregistry.writer"
  member     = "serviceAccount:${var.github_actions_service_account_email}"
}
