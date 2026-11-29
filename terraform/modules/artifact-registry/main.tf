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

resource "google_artifact_registry_repository_iam_member" "github_actions_writer" {
  project    = var.project_id
  location   = google_artifact_registry_repository.this.location
  repository = google_artifact_registry_repository.this.repository_id
  role       = "roles/artifactregistry.writer"
  member     = "serviceAccount:${var.github_actions_service_account_email}"
}
