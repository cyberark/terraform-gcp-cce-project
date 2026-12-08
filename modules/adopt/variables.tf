# ============================================================================
# ADOPT MODULE - Variables
# ============================================================================

variable "onboarding" {
  description = "The existing CCE onboarding, as read from the idsec_cce_gcp_project data source, or null when no onboarding is adopted."
  type = object({
    id              = string
    onboarding_type = string
    service_names   = list(string)
    parameters      = any
  })
  default = null

  validation {
    condition     = var.onboarding == null || contains(["programmatic", "terraform_provider"], try(var.onboarding.onboarding_type, ""))
    error_message = "Only programmatic onboardings can be adopted; onboarding ${try(var.onboarding.id, "")} has onboarding_type \"${try(var.onboarding.onboarding_type, "")}\"."
  }
}

variable "enabled_services" {
  description = "CCE service names enabled on the calling module (dpa)."
  type        = list(string)
}

variable "adopt_services" {
  description = "Module services whose existing GCP resources are adopted (sia)."
  type        = list(string)
}

variable "overrides" {
  description = "Per-service hex suffixes that replace the ones parsed from the onboarding parameters, for names that follow the naming convention."
  type = object({
    sia_suffix = optional(string)
  })
  default = {}
}

variable "names" {
  description = "Exact names of existing resources, for names CCE does not store that do not follow the naming convention. Take precedence over every other source."
  type = object({
    sia = optional(object({
      service_account_id = optional(string)
      pool_id            = optional(string)
      provider_id        = optional(string)
      role_id            = optional(string)
    }), {})
  })
  default = {}
}
