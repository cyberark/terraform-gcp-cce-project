# ============================================================================
# ONE-TIME IMPORT BLOCKS - copy this file next to your module call
# ============================================================================
#
# These blocks hand the existing resources over to the module "gcp_project_cce" in main.tf.
#
#   1. Copy this file as-is into the directory that calls the module. If your module
#      block is not named "gcp_project_cce", replace every "gcp_project_cce" below with its name.
#   2. Run `terraform plan`: every existing resource shows "will be imported" and nothing
#      is replaced. Then run `terraform apply`.
#   3. Delete this file. The resources are now in the Terraform state, so these blocks have
#      no further effect (Terraform treats an import of a resource already in state as a
#      no-op). Keep adopt_existing in the module call.
#
# You do not need to edit the IDs: the module computes them from adopt_existing and outputs
# them as import_ids. Each block runs only when its part is adopted; blocks for resources that
# are not adopted (adopt_existing.services) do nothing, so you can keep all of them.
#
# Importing only part of the resources: to create a single resource instead of importing it
# (for example a service account that was deleted), delete its block below: the module then
# creates it under the adopted name.
#
# Requires Terraform >= 1.7 (for_each in import blocks); the module requires >= 1.8.5.
# ============================================================================

# ---- CCE onboarding (adopt_existing.onboarding_id) --------------------------
# Delete this block only if you do not adopt an onboarding.

import {
  for_each = module.gcp_project_cce.import_ids.onboarding
  to       = module.gcp_project_cce.idsec_cce_gcp_project.add_project[0]
  id       = each.value
}

# ---- Cloud Resource Manager API (adopted together with the onboarding) --------
# The module enables this API to read the project. It follows the onboarding: it is imported
# whenever adopt_existing.onboarding_id is set, and it is not listed in adopt_existing.services.

import {
  for_each = module.gcp_project_cce.import_ids.cce
  to       = module.gcp_project_cce.module.cce[0].google_project_service.cloudresourcemanager
  id       = each.value.cloudresourcemanager_api
}

# ---- SIA ("sia" in adopt_existing.services) ---------------------------------

import {
  for_each = module.gcp_project_cce.import_ids.sia
  to       = module.gcp_project_cce.module.sia[0].google_project_service.cloudresourcemanager[0]
  id       = each.value.cloudresourcemanager_api
}

import {
  for_each = module.gcp_project_cce.import_ids.sia
  to       = module.gcp_project_cce.module.sia[0].google_project_service.iamcredentials[0]
  id       = each.value.iamcredentials_api
}

import {
  for_each = module.gcp_project_cce.import_ids.sia
  to       = module.gcp_project_cce.module.sia[0].google_project_service.iam[0]
  id       = each.value.iam_api
}

import {
  for_each = module.gcp_project_cce.import_ids.sia
  to       = module.gcp_project_cce.module.sia[0].google_project_iam_custom_role.sia_role[0]
  id       = each.value.role
}

import {
  for_each = module.gcp_project_cce.import_ids.sia
  to       = module.gcp_project_cce.module.sia[0].google_service_account.sia_sa[0]
  id       = each.value.service_account
}

import {
  for_each = module.gcp_project_cce.import_ids.sia
  to       = module.gcp_project_cce.module.sia[0].google_project_iam_member.sia_sa_role_binding[0]
  id       = each.value.role_binding
}

import {
  for_each = module.gcp_project_cce.import_ids.sia
  to       = module.gcp_project_cce.module.sia[0].google_iam_workload_identity_pool.sia_pool[0]
  id       = each.value.pool
}

import {
  for_each = module.gcp_project_cce.import_ids.sia
  to       = module.gcp_project_cce.module.sia[0].google_iam_workload_identity_pool_provider.sia_provider[0]
  id       = each.value.provider
}

import {
  for_each = module.gcp_project_cce.import_ids.sia
  to       = module.gcp_project_cce.module.sia[0].google_service_account_iam_member.sia_wif_binding[0]
  id       = each.value.wif_binding
}
