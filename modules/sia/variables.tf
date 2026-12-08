# ============================================================================
# SIA SERVICE MODULE - Variables
# ============================================================================

variable "dpa_service" {
  description = "SIA WIF configuration fetched from idsec_cce_gcp_identity_params (the \"dpa\" entry). When null, the module creates nothing."
  type = object({
    identity_app_id  = string # AWS account ID of the SIA service
    identity_user_id = string # AWS role ARN of the SIA service (global_role_arn)
  })
  default = null
}

variable "project_id" {
  description = "ID of the GCP project where the SIA custom role, service account and Workload Identity pool are created"
  type        = string
}

variable "existing" {
  description = "Names of already-deployed SIA resources to adopt. When set, these names are used instead of generated ones and the resources are imported."
  type = object({
    service_account_id = string
    pool_id            = string
    provider_id        = string
    role_id            = string
  })
  default = null
}
