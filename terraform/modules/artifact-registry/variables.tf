variable "project_id" {
  description = "Google Cloud project ID for Artifact Registry."
  type        = string
}

variable "region" {
  description = "Region for the Docker repository."
  type        = string
}

variable "repository_id" {
  description = "Artifact Registry Docker repository ID."
  type        = string
  default     = "kambista-challenge"
}
