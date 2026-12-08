# ============================================================================
# ADOPT MODULE - Resolves the names of existing resources being adopted
# No resources: validates the adoption and resolves the names the service
# modules reuse for the adopted services. Each name comes from, in order:
#   1. adopt_existing.names (set by the user)
#   2. the name CCE stored for the onboarding
#   3. the module naming convention, from the resource suffix
# ============================================================================

terraform {
  required_version = ">= 1.8.5"
}

locals {
  stored_dpa = try(var.onboarding.parameters.dpa, {})

  # CCE service names (dpa) of the adopted module services
  adopted_service_names = [for s in var.adopt_services : s == "sia" ? "dpa" : s]
  module_services       = [for s in var.enabled_services : s == "dpa" ? "sia" : s]

  sia_stored_sa = try(local.stored_dpa.serviceAccountId, null)
  sia_suffix = try(coalesce(
    var.overrides.sia_suffix,
    try(regex("^idira-sia-sa-([0-9a-f]+)$", local.sia_stored_sa)[0], null),
  ), null)

  sia = contains(var.adopt_services, "sia") ? {
    service_account_id = try(coalesce(
      var.names.sia.service_account_id,
      local.sia_stored_sa,
      local.sia_suffix != null ? "idira-sia-sa-${local.sia_suffix}" : null,
    ), null)
    pool_id = try(coalesce(
      var.names.sia.pool_id,
      try(local.stored_dpa.poolId, null),
      local.sia_suffix != null ? "idira-sia-wip-${local.sia_suffix}" : null,
    ), null)
    provider_id = try(coalesce(
      var.names.sia.provider_id,
      try(local.stored_dpa.providerId, null),
      "idira-sia-provider",
    ), null)
    role_id = try(coalesce(
      var.names.sia.role_id,
      local.sia_suffix != null ? "idira_sia_role_${local.sia_suffix}" : null,
    ), null)
  } : null

  unresolved = local.sia == null ? [] : [for name, value in local.sia : "sia.${name}" if value == null]

  # Checks that only apply before the onboarding is imported (a programmatic onboarding)
  programmatic        = try(var.onboarding.onboarding_type, null) == "programmatic"
  onboarded           = try(var.onboarding.service_names, [])
  onboarded_disabled  = [for s in local.onboarded : s if !contains(var.enabled_services, s)]
  onboarded_unadopted = [for s in local.onboarded : s if !contains(local.adopted_service_names, s)]
  adopted_not_enabled = [for s in var.adopt_services : s if !contains(local.module_services, s)]
}
