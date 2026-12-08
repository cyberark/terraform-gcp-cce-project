# ============================================================================
# ROOT MODULE - Outputs
# ============================================================================

output "onboarding_id" {
  description = "CCE onboarding ID for this GCP project. Returns null when no service is enabled."
  value       = one(idsec_cce_gcp_project.add_project[*].id)
}

output "import_ids" {
  description = <<-EOT
    Import IDs of the resources being adopted (adopt_existing), consumed by the import blocks in
    examples/import. One map per part of the module (onboarding, cce, sia); each holds a single "this" entry
    with the import IDs, or is empty when that part is not adopted, so its import blocks do nothing.
  EOT
  value = {
    onboarding = { for key in try(local.adopted.onboarding_id, null) == null ? [] : ["this"] : key => local.adopted.onboarding_id }
    cce        = try(module.cce[0].import_ids, {})
    sia        = try(module.sia[0].import_ids, {})
  }
}
