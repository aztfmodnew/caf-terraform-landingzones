locals {
  effective_parent_resource_id = coalesce(
    var.parent_resource_id,
    data.azapi_client_config.current.tenant_id
  )

  # In "epac" mode, default to the bundled MG-only architecture so Terraform manages
  # Management Groups & subscription placement while EPAC owns all Policies and AMBA.
  effective_architecture_name = coalesce(
    var.architecture_name,
    var.governance_mode == "epac" ? "epac_mg_only" : (var.enable_amba ? "alz_amba" : "alz")
  )
}

module "alz" {
  source  = "Azure/avm-ptn-alz/azurerm"
  version = "~> 0.24.0"

  architecture_name  = local.effective_architecture_name
  location           = var.location
  parent_resource_id = local.effective_parent_resource_id
  enable_telemetry   = var.enable_telemetry

  subscription_placement            = var.subscription_placement
  policy_default_values             = var.governance_mode == "epac" ? {} : var.policy_default_values
  policy_assignments_to_modify      = var.governance_mode == "epac" ? {} : var.policy_assignments_to_modify
  management_group_role_assignments = var.management_group_role_assignments
  parent_id_overrides               = var.parent_id_overrides
}
