variable "governance_mode" {
  description = "Governance operating model: 'terraform_alz' (default: Management Groups + ALZ Policies + optional AMBA in Terraform) or 'epac' (Management Groups & subscription placement only; Policies and AMBA delegated to Enterprise Policy as Code)."
  type        = string
  default     = "terraform_alz"

  validation {
    condition     = contains(["terraform_alz", "epac"], var.governance_mode)
    error_message = "governance_mode must be either 'terraform_alz' or 'epac'."
  }
}

variable "enable_amba" {
  description = "Enable Azure Monitor Baseline Alerts (AMBA) via the official ALZ Library (platform/amba). Ignored when governance_mode = 'epac'."
  type        = bool
  default     = false
}

variable "location" {
  description = "Default Azure region for ALZ policy managed identities (e.g. westeurope)."
  type        = string
}

variable "parent_resource_id" {
  description = "Parent Management Group ID (without /providers/Microsoft.Management/managementGroups/ prefix). Defaults to the current Entra ID Tenant Root Group."
  type        = string
  default     = null
}

variable "architecture_name" {
  description = "Optional explicit ALZ architecture definition name. Defaults to 'alz', 'alz_amba' (when enable_amba = true), or 'epac_mg_only' (when governance_mode = 'epac')."
  type        = string
  default     = null
}

variable "alz_library_ref" {
  description = "Pinned tag/ref for the official Azure Landing Zones library (platform/alz)."
  type        = string
  default     = "2025.09.0"
}

variable "amba_library_ref" {
  description = "Pinned tag/ref for the official Azure Monitor Baseline Alerts library (platform/amba)."
  type        = string
  default     = "2025.04.0"
}

variable "extra_library_references" {
  description = "Optional additional ALZ library references (for example, organization-specific custom archetypes or Sovereign Landing Zone overlays)."
  type = list(object({
    path       = optional(string)
    ref        = optional(string)
    custom_url = optional(string)
  }))
  default = []
}

variable "subscription_placement" {
  description = "Map of subscriptions to place into Management Groups ({ key = { subscription_id = string, management_group_name = string } })."
  type = map(object({
    subscription_id       = string
    management_group_name = string
  }))
  default = {}
}

variable "policy_default_values" {
  description = "Map of JSON-encoded policy default values (for example Log Analytics workspace ID, AMBA management subscription ID, alert email recipients)."
  type        = map(string)
  default     = {}
}

variable "policy_assignments_to_modify" {
  description = "Map of per-management-group policy assignment overrides passed directly to Azure/avm-ptn-alz/azurerm."
  type        = any
  default     = {}
}

variable "management_group_role_assignments" {
  description = "Optional RBAC role assignments scoped to Management Groups."
  type        = any
  default     = {}
}

variable "parent_id_overrides" {
  description = "Optional parent_id casing overrides for brownfield Azure Management Groups."
  type        = any
  default     = {}
}

variable "enable_telemetry" {
  description = "Enable or disable Microsoft AVM telemetry."
  type        = bool
  default     = false
}

# Standard Rover / CAF landing zone variables (accepted for seamless Rover CLI execution)
variable "landingzone" {
  description = "CAF landingzone metadata block."
  type        = any
  default     = {}
}

variable "global_settings" {
  description = "CAF global_settings block."
  type        = any
  default     = {}
}

variable "environment" {
  description = "CAF environment name injected by Rover."
  type        = string
  default     = "sandpit"
}

variable "tenant_id" {
  description = "Entra ID tenant ID injected by Rover."
  type        = string
  default     = null
}

variable "logged_user_objectId" {
  description = "Logged-in principal object ID injected by Rover."
  type        = string
  default     = null
}

variable "logged_aad_app_objectId" {
  description = "Logged-in service principal object ID injected by Rover."
  type        = string
  default     = null
}

variable "tfstate_subscription_id" {
  description = "Subscription ID hosting Terraform remote state (injected by Rover)."
  type        = string
  default     = null
}

variable "tfstate_storage_account_name" {
  description = "Storage account hosting Terraform remote state (injected by Rover)."
  type        = string
  default     = null
}

variable "tfstate_resource_group_name" {
  description = "Resource group hosting Terraform remote state (injected by Rover)."
  type        = string
  default     = null
}

variable "tfstate_container_name" {
  description = "Container hosting Terraform remote state (injected by Rover)."
  type        = string
  default     = null
}

variable "lower_storage_account_name" {
  description = "Lower-level state storage account (injected by Rover)."
  type        = string
  default     = null
}

variable "lower_resource_group_name" {
  description = "Lower-level state resource group (injected by Rover)."
  type        = string
  default     = null
}

variable "lower_container_name" {
  description = "Lower-level state container (injected by Rover)."
  type        = string
  default     = null
}
