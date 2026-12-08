terraform {
  required_version = ">= 1.8.5"
}

# Bring a GCP project that is already onboarded to CCE (for example programmatically,
# through the API) under this module, without recreating or renaming anything.
#
# adopt_existing tells the module which resources already exist and what they are called.
# The one-time import blocks in imports.tf then take them over on the next apply.
# Keep this block after the import: the module keeps resolving the resource names from it.
module "gcp_project_cce" {
  source     = "cyberark/cce-project/gcp"
  version    = "0.1.0"
  project_id = var.project_id

  sia = {
    enable = true
  }

  adopt_existing = {
    enabled = true

    # CCE onboarding to adopt. Omit to create a new onboarding for the adopted resources.
    onboarding_id = var.onboarding_id

    # Services whose GCP resources already exist. Defaults to every enabled service.
    # When adopting an onboarding, it must include every onboarded service.
    services = var.adopt_services

    # Only for names that do not follow the module naming convention, for example:
    # names = {
    #   sia = { role_id = "my_sia_role" }
    # }
  }
}
