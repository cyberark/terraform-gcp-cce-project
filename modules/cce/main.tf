# ============================================================================
# CCE SERVICE MODULE - Resources
# Looks up the project number and the parent organization ID for the CCE
# registration. The organization is found through the Cloud Resource Manager
# ancestry API, which also works when the project is nested under one or more
# folders, where data.google_project.org_id would return empty.
# ============================================================================

terraform {
  required_version = ">= 1.8.5"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 5.0"
    }
    http = {
      source  = "hashicorp/http"
      version = ">= 3.3"
    }
  }
}

# The project lookups below call the Cloud Resource Manager API, so it must be
# enabled before they are read. On a fresh project the reads are deferred to apply.
resource "google_project_service" "cloudresourcemanager" {
  project            = var.project_id
  service            = "cloudresourcemanager.googleapis.com"
  disable_on_destroy = false
}

# Provides the active access token for authenticating GCP API calls
data "google_client_config" "default" {}

# Fetches project metadata (name, number, etc.) for the onboarded project.
data "google_project" "current" {
  project_id = var.project_id

  depends_on = [google_project_service.cloudresourcemanager]
}

# Cloud Resource Manager v1 ancestry API returns the full ancestor chain:
# project → folder(s) → organization
# The bearer token in request_headers is stored in the Terraform state. It is a
# short-lived access token (about 1 hour), but treat the state as sensitive.
data "http" "project_ancestry" {
  url    = "https://cloudresourcemanager.googleapis.com/v1/projects/${var.project_id}:getAncestry"
  method = "POST"

  request_headers = {
    Authorization = "Bearer ${data.google_client_config.default.access_token}"
    Content-Type  = "application/json"
  }

  # A single dropped connection must not fail a plan, apply or destroy: retry the request.
  # The retry block needs hashicorp/http 3.3.0 or later.
  retry {
    attempts     = 3
    min_delay_ms = 2000
  }

  depends_on = [google_project_service.cloudresourcemanager]

  lifecycle {
    postcondition {
      condition     = contains([200, 201, 204], self.status_code)
      error_message = "Failed to retrieve the parent organization ID of project ${var.project_id}: the Cloud Resource Manager getAncestry API returned HTTP ${self.status_code}. Check that the principal running Terraform has resourcemanager.projects.get on the project. Response: ${self.response_body}"
    }
  }
}

locals {
  ancestry_response = jsondecode(data.http.project_ancestry.response_body)
  # Empty when the project has no parent organization
  org_id = try(
    [for ancestor in local.ancestry_response.ancestor : ancestor.resourceId.id
    if ancestor.resourceId.type == "organization"][0],
    ""
  )
}
