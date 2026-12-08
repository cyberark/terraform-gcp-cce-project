# ============================================================================
# ROOT MODULE - Resources
# ============================================================================

terraform {
  required_version = ">= 1.8.5"
  required_providers {
    idsec = {
      source  = "cyberark/idsec"
      version = "~> 0.16.0"
    }
    time = {
      source  = "hashicorp/time"
      version = ">= 0.9.0"
    }
  }
}

locals {
  at_least_1_service_enabled = var.sia.enable
}

check "at_least_one_service_enabled" {
  assert {
    condition     = local.at_least_1_service_enabled
    error_message = "No service is enabled (sia.enable = false), so this module creates nothing and does not register the project with CCE. Set sia = { enable = true } to onboard the project."
  }
}

# Fetch the per-service WIF identity parameters from the Idira tenant. Only read when a service is enabled.
data "idsec_cce_gcp_identity_params" "this" {
  count = local.at_least_1_service_enabled ? 1 : 0

  lifecycle {
    postcondition {
      condition     = !var.sia.enable || contains(keys(self.identity_params), "dpa")
      error_message = "The Idira tenant returned no SIA identity parameters (identity_params[\"dpa\"]). Make sure SIA is activated on the tenant."
    }
  }
}

locals {
  adopt            = var.adopt_existing.enabled
  adopt_onboarding = local.adopt && var.adopt_existing.onboarding_id != null
  adopt_services   = local.adopt ? coalesce(var.adopt_existing.services, var.sia.enable ? ["sia"] : []) : []
}

# Existing onboarding being adopted (adopt_existing.onboarding_id)
data "idsec_cce_gcp_project" "existing" {
  count = local.adopt_onboarding ? 1 : 0
  id    = var.adopt_existing.onboarding_id
}

# Validates the adoption and resolves the existing resource names
module "adopt" {
  source = "./modules/adopt"
  count  = local.adopt ? 1 : 0
  onboarding = local.adopt_onboarding ? {
    id              = var.adopt_existing.onboarding_id
    onboarding_type = data.idsec_cce_gcp_project.existing[0].onboarding_type
    service_names   = [for s in data.idsec_cce_gcp_project.existing[0].services_data : s.name]
    parameters      = data.idsec_cce_gcp_project.existing[0].parameters
  } : null
  enabled_services = var.sia.enable ? ["dpa"] : []
  adopt_services   = local.adopt_services
  overrides        = var.adopt_existing.overrides
  names            = var.adopt_existing.names
}

locals {
  adopted = local.adopt ? module.adopt[0].resolved : null

  # One entry per enabled service. "dpa" is the CCE service name for SIA, and
  # "0.0.1" is the version of the SIA service resources this module creates.
  # Add new services to this list as they are supported.
  services_list = flatten([
    var.sia.enable ? [{
      service_name = "dpa"
      version      = "0.0.1"
      resources = {
        serviceAccountId = module.sia[0].service_account_id
        poolId           = module.sia[0].workload_identity_pool_id
        providerId       = module.sia[0].workload_identity_pool_provider_id
      }
    }] : [],
  ])
}

module "sia" {
  count      = var.sia.enable ? 1 : 0
  source     = "./modules/sia"
  project_id = var.project_id
  existing   = try(local.adopted.sia, null)
  dpa_service = var.sia.enable ? {
    identity_app_id  = data.idsec_cce_gcp_identity_params.this[0].identity_params["dpa"].identity_app_id
    identity_user_id = data.idsec_cce_gcp_identity_params.this[0].identity_params["dpa"].identity_user_id
  } : null
}

module "cce" {
  count      = local.at_least_1_service_enabled ? 1 : 0
  source     = "./modules/cce"
  project_id = var.project_id
  adopt      = local.adopt_onboarding
}

# Wait 30 seconds for the module-created GCP resources (IAM bindings and Workload
# Identity pools are eventually consistent) to propagate before registering the
# project with CCE. Registering before they are ready fails.
resource "time_sleep" "wait_for_modules" {
  count = local.at_least_1_service_enabled ? 1 : 0

  create_duration = "30s"

  depends_on = [module.sia, module.cce]
}

# Register the GCP project with CCE
resource "idsec_cce_gcp_project" "add_project" {
  count           = local.at_least_1_service_enabled ? 1 : 0
  project_id      = var.project_id
  organization_id = module.cce[0].organization_id
  project_number  = module.cce[0].project_number

  # Adopting an onboarding that was created through the programmatic API: the provider refuses to update it
  # unless this is set, and the apply then converts it, after which it can be managed only through Terraform.
  onboarding_type = local.adopt_onboarding ? "terraform_provider" : null

  services = local.services_list

  depends_on = [module.sia, module.cce, time_sleep.wait_for_modules]
}
