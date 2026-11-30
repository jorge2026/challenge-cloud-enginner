variable "project_id" {
  description = "Google Cloud project ID for monitoring resources."
  type        = string
}

variable "kubernetes_namespace" {
  description = "Namespace filtered by the dashboard and alert policy."
  type        = string
  default     = "quotes"
}
