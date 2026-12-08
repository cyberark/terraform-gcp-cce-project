# ============================================================================
# EXAMPLE sia - Resources
# ============================================================================

terraform {
  required_version = ">= 1.8.5"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 5.0"
    }
    idsec = {
      source  = "cyberark/idsec"
      version = "~> 0.16.0"
    }
  }
}

provider "google" {
  # Credentials come from Application Default Credentials:
  # gcloud auth application-default login
}

provider "idsec" {
  # Configured through the IDSEC_* environment variables. See README.md.
}

# Onboard a single GCP project to CCE with SIA enabled.
module "gcp_project_cce" {
  source     = "cyberark/cce-project/gcp"
  version    = "0.1.0"
  project_id = var.project_id
  sia = {
    enable = true
  }
}
