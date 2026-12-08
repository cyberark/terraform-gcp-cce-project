# ============================================================================
# CCE SERVICE MODULE - Outputs
# ============================================================================

output "organization_id" {
  description = "The discovered parent organization ID for the project. Empty when the project has no parent organization."
  value       = local.org_id
}

output "project_name" {
  description = "The GCP project name"
  value       = data.google_project.current.name
}

output "project_number" {
  description = "GCP project number"
  value       = data.google_project.current.number
}

output "import_ids" {
  description = "Import ID of the existing Cloud Resource Manager API enablement, keyed \"this\"; empty when the project is not adopted."
  value = {
    for key in var.adopt ? ["this"] : [] : key => {
      cloudresourcemanager_api = "${var.project_id}/cloudresourcemanager.googleapis.com"
    }
  }
}
