# ============================================================================
# SIA SERVICE MODULE - Resources
# SIA was previously called DPA (Dynamic Privileged Access). Resource and
# variable names keep "dpa" for backward compatibility with existing state.
# ============================================================================

terraform {
  required_version = ">= 1.8.5"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = ">= 3.0"
    }
  }
}

# Random suffix for unique resource IDs (8 hex characters)
resource "random_id" "dpa_suffix" {
  byte_length = 4
}

# ---------------------------------------------------------------------------
# Locals
# ---------------------------------------------------------------------------
locals {
  enable_dpa         = var.dpa_service != null
  role_name          = var.existing != null ? var.existing.role_id : "idira_sia_role_${random_id.dpa_suffix.hex}"
  service_account_id = var.existing != null ? var.existing.service_account_id : "idira-sia-sa-${random_id.dpa_suffix.hex}"
  pool_id            = var.existing != null ? var.existing.pool_id : "idira-sia-wip-${random_id.dpa_suffix.hex}"
  provider_id        = var.existing != null ? var.existing.provider_id : "idira-sia-provider"
}

# ---------------------------------------------------------------------------
# Enable Project APIs
# iamcredentials is not used during apply; SIA needs it at runtime to exchange
# federated tokens for service account access tokens.
# APIs stay enabled after terraform destroy (disable_on_destroy = false).
# ---------------------------------------------------------------------------
resource "google_project_service" "cloudresourcemanager" {
  count              = local.enable_dpa ? 1 : 0
  project            = var.project_id
  service            = "cloudresourcemanager.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "iamcredentials" {
  count              = local.enable_dpa ? 1 : 0
  project            = var.project_id
  service            = "iamcredentials.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "iam" {
  count              = local.enable_dpa ? 1 : 0
  project            = var.project_id
  service            = "iam.googleapis.com"
  disable_on_destroy = false
}

# ---------------------------------------------------------------------------
# 1. Custom IAM Role at the project level
# ---------------------------------------------------------------------------
resource "google_project_iam_custom_role" "sia_role" {
  count       = local.enable_dpa ? 1 : 0
  role_id     = local.role_name
  project     = var.project_id
  title       = "Idira SIA Discovery Service Role"
  description = "Allows Idira SIA to list and view GCP compute instances"

  permissions = [
    "compute.instances.get",
    "compute.instances.list",
  ]

  depends_on = [google_project_service.iam]

  lifecycle {
    precondition {
      condition     = var.project_id != ""
      error_message = "project_id must not be empty."
    }
  }
}

# ---------------------------------------------------------------------------
# 2. Service Account in the project
# ---------------------------------------------------------------------------
resource "google_service_account" "sia_sa" {
  count        = local.enable_dpa ? 1 : 0
  account_id   = local.service_account_id
  display_name = "Idira SIA Service Account"
  project      = var.project_id

  depends_on = [google_project_service.iam]
}

# ---------------------------------------------------------------------------
# 3. Bind the service account to the custom role at the project level
# ---------------------------------------------------------------------------
resource "google_project_iam_member" "sia_sa_role_binding" {
  count   = local.enable_dpa ? 1 : 0
  project = var.project_id
  role    = google_project_iam_custom_role.sia_role[0].id
  member  = "serviceAccount:${google_service_account.sia_sa[0].email}"

  depends_on = [google_project_service.cloudresourcemanager]
}

# ---------------------------------------------------------------------------
# 4a. Workload Identity Pool
# ---------------------------------------------------------------------------
resource "google_iam_workload_identity_pool" "sia_pool" {
  count                     = local.enable_dpa ? 1 : 0
  workload_identity_pool_id = local.pool_id
  project                   = var.project_id
  display_name              = "IdiraSiaPool"
  description               = "Workload identity pool for Idira SIA"

  depends_on = [google_project_service.iam]
}

# ---------------------------------------------------------------------------
# 4b. Workload Identity Pool Provider (AWS)
# ---------------------------------------------------------------------------
resource "google_iam_workload_identity_pool_provider" "sia_provider" {
  count                              = local.enable_dpa ? 1 : 0
  workload_identity_pool_id          = google_iam_workload_identity_pool.sia_pool[0].workload_identity_pool_id
  workload_identity_pool_provider_id = local.provider_id
  project                            = var.project_id

  aws {
    account_id = var.dpa_service.identity_app_id
  }

  attribute_mapping = {
    "google.subject"     = "assertion.arn.extract('assumed-role/{role_name}/')"
    "attribute.role_arn" = "'arn:aws:iam::' + assertion.account + ':role/' + assertion.arn.extract('assumed-role/{role_name}/')"
  }

  attribute_condition = "attribute.role_arn == '${var.dpa_service.identity_user_id}'"
}

# ---------------------------------------------------------------------------
# 4c. Bind the service account to the WIF pool
#     The binding covers the whole pool (/*). Access is restricted to the
#     SIA AWS role by the provider's attribute_condition above.
# ---------------------------------------------------------------------------
data "google_project" "project" {
  count      = local.enable_dpa ? 1 : 0
  project_id = var.project_id
}

resource "google_service_account_iam_member" "sia_wif_binding" {
  count              = local.enable_dpa ? 1 : 0
  service_account_id = google_service_account.sia_sa[0].name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/projects/${data.google_project.project[0].number}/locations/global/workloadIdentityPools/${google_iam_workload_identity_pool.sia_pool[0].workload_identity_pool_id}/*"
}
