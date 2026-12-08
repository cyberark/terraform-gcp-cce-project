# ============================================================================
# ADOPT MODULE - Outputs
# ============================================================================

output "resolved" {
  description = <<-EOT
    The adoption, available only once it is valid and every name is resolved, so nothing is imported
    (importing the onboarding converts it to terraform_provider) when adoption cannot succeed:
    onboarding_id (null when no onboarding is adopted), and the names of the existing sia resources
    (service_account_id, pool_id, provider_id, role_id), null when SIA is not adopted.
  EOT
  value = {
    onboarding_id = try(var.onboarding.id, null)
    sia           = local.sia
  }

  precondition {
    condition     = length(local.adopted_not_enabled) == 0
    error_message = "adopt_existing.services [${join(", ", local.adopted_not_enabled)}] are not enabled on the module. Adopt only enabled services."
  }

  precondition {
    condition     = length(local.unresolved) == 0
    error_message = "Could not resolve the names of the existing resources [${join(", ", local.unresolved)}]: CCE does not store them and they do not follow the module naming convention. Set them in adopt_existing.names."
  }

  precondition {
    condition     = !local.programmatic || length(local.onboarded_disabled) == 0
    error_message = "Onboarding services [${join(", ", local.onboarded_disabled)}] are not enabled on the module. Enable every onboarded service so adoption does not remove any."
  }

  precondition {
    condition     = !local.programmatic || length(local.onboarded_unadopted) == 0
    error_message = "When adopting an onboarding, adopt_existing.services must include every onboarded service (missing: [${join(", ", [for s in local.onboarded_unadopted : s == "dpa" ? "sia" : s])}]), so the onboarding keeps pointing at its existing resources."
  }
}
