# ============================================================================
# EXAMPLE import - Variables
# ============================================================================

variable "project_id" {
  description = "GCP project ID that is onboarded to CCE"
  type        = string
}

variable "onboarding_id" {
  description = "ID of the existing CCE project onboarding, or null to create a new onboarding"
  type        = string
  default     = null
}

variable "adopt_services" {
  description = "Services whose GCP resources already exist (sia), or null for every enabled service"
  type        = list(string)
  default     = null
}
