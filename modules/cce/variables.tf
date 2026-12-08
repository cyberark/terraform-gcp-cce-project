# ============================================================================
# CCE SERVICE MODULE - Variables
# ============================================================================

variable "project_id" {
  description = "ID of the GCP project to look up and register with CCE. The Cloud Resource Manager API is enabled in this project."
  type        = string
}

variable "adopt" {
  description = "True when the project onboarding is being adopted: the API enablement it needs already exists, so the import block in examples/import takes it over instead of creating it."
  type        = bool
  default     = false
}
