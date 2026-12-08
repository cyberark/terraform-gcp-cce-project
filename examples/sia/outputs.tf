# ============================================================================
# EXAMPLE sia - Outputs
# ============================================================================

output "onboarding_id" {
  description = "CCE onboarding ID for this GCP project."
  value       = module.gcp_project_cce.onboarding_id
}
