# ============================================================================
# SIA SERVICE MODULE - Outputs
# ============================================================================

output "service_account_id" {
  description = "The account ID of the SIA service account (account_id, not the email)"
  value       = local.enable_dpa ? google_service_account.sia_sa[0].account_id : null
}

output "workload_identity_pool_id" {
  description = "The workload identity pool ID for SIA"
  value       = local.enable_dpa ? google_iam_workload_identity_pool.sia_pool[0].workload_identity_pool_id : null
}

output "workload_identity_pool_provider_id" {
  description = "The workload identity pool provider ID for SIA"
  value       = local.enable_dpa ? google_iam_workload_identity_pool_provider.sia_provider[0].workload_identity_pool_provider_id : null
}

output "sia_config" {
  description = "Key configuration values of the deployed SIA resources, used by the test suite to validate the deployment. Not exposed by the root module."
  value = local.enable_dpa ? {
    # Exact permission set on the custom role — should match the module's hardcoded list.
    role_permissions = sort(google_project_iam_custom_role.sia_role[0].permissions)
    # WIF pool lifecycle state — must be ACTIVE (not DELETED) after apply.
    wif_pool_state = google_iam_workload_identity_pool.sia_pool[0].state
    # AWS account ID of the SIA service, fetched from the Idira tenant at apply
    # time via idsec_cce_gcp_identity_params. Non-empty proves the WIF provider
    # trusts the real SIA identity.
    wif_provider_aws_account_id = google_iam_workload_identity_pool_provider.sia_provider[0].aws[0].account_id
  } : null
}

output "import_ids" {
  description = "Import IDs of the existing SIA resources, keyed \"this\"; empty when the resources are not adopted."
  value = {
    for key in local.enable_dpa && var.existing != null ? ["this"] : [] : key => {
      cloudresourcemanager_api = "${var.project_id}/cloudresourcemanager.googleapis.com"
      iamcredentials_api       = "${var.project_id}/iamcredentials.googleapis.com"
      iam_api                  = "${var.project_id}/iam.googleapis.com"
      role                     = local.role_path
      service_account          = "projects/${var.project_id}/serviceAccounts/${local.sa_email}"
      role_binding             = "${var.project_id} ${local.role_path} serviceAccount:${local.sa_email}"
      pool                     = local.pool_name
      provider                 = "${local.pool_name}/providers/${local.provider_id}"
      wif_binding              = "projects/${var.project_id}/serviceAccounts/${local.sa_email} roles/iam.workloadIdentityUser principalSet://iam.googleapis.com/projects/${data.google_project.project[0].number}/locations/global/workloadIdentityPools/${local.pool_id}/*"
    }
  }
}
