# ============================================================================
# ROOT MODULE - Variables
# ============================================================================

variable "project_id" {
  description = "ID of the GCP project to onboard. The SIA resources are created in this project, and it is the project registered with CCE."
  type        = string

  validation {
    condition     = can(regex("^([a-z0-9.-]+:)?[a-z][a-z0-9-]{4,28}[a-z0-9]$", var.project_id))
    error_message = "project_id must be a GCP project ID (6-30 characters: lowercase letters, digits and hyphens, starting with a letter), not a project number."
  }
}

variable "sia" {
  description = "SIA (Secure Infrastructure Access) configuration. Set enable = true to onboard SIA. The SIA identity parameters are fetched from the Idira tenant at apply time."
  type = object({
    enable = optional(bool, false)
  })
  nullable = false
  default  = { enable = false }
}

variable "adopt_existing" {
  description = <<-EOT
    Adopt resources that already exist (typically a project onboarded to CCE programmatically), so the
    module reuses their names instead of generating new ones. The module does not import anything itself:
    copy the import blocks from examples/import into your root configuration, run apply once, then delete them.
    services lists the services whose GCP resources are adopted (sia); it defaults to every enabled service.
    onboarding_id is the CCE onboarding ID to adopt; omit it to create a new onboarding. When set, services
    must include every onboarded service. Resource names come from, in order: names (exact names, for
    resources that do not follow the module naming convention), the names CCE stored for the onboarding,
    and the naming convention applied to the resource suffix. overrides.sia_suffix replaces the suffix
    parsed from the stored names. CCE does not store the SIA custom role ID, so set names.sia.role_id
    when it does not follow the convention; the plan fails and lists any name it cannot resolve.
    Keep this block in place after adoption: resource names keep resolving from it.
  EOT
  type = object({
    enabled       = optional(bool, false)
    onboarding_id = optional(string)
    services      = optional(list(string))
    overrides = optional(object({
      sia_suffix = optional(string)
    }), {})
    names = optional(object({
      sia = optional(object({
        service_account_id = optional(string)
        pool_id            = optional(string)
        provider_id        = optional(string)
        role_id            = optional(string)
      }), {})
    }), {})
  })
  default = {}

  validation {
    condition     = try(length(var.adopt_existing.onboarding_id) > 0, var.adopt_existing.onboarding_id == null)
    error_message = "adopt_existing.onboarding_id must be a non-empty onboarding ID, or omitted to create a new onboarding."
  }

  validation {
    condition     = alltrue([for s in coalesce(var.adopt_existing.services, []) : s == "sia"])
    error_message = "adopt_existing.services may only contain sia."
  }
}
