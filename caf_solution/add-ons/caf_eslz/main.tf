
terraform {
  required_providers {
    azurerm = {
      source = "hashicorp/azurerm"
      # Pinned to ~> 3.108 by upstream Azure/caf-enterprise-scale/azurerm v6.3.1.
      # Upgrading to azurerm 4.x/5.x requires migrating to Azure/avm-ptn-alz/azurerm.
      version = "~> 3.108"
    }
  }
  required_version = ">= 1.8.0"
}

provider "azurerm" {
  partner_id = "ca4078f8-9bc4-471b-ab5b-3af6b86a42c8"
  # partner identifier for CAF Terraform landing zones.
  features {}
}

provider "azurerm" {
  partner_id = "ca4078f8-9bc4-471b-ab5b-3af6b86a42c8"
  alias      = "connectivity"
  features {}
  subscription_id = local.subscription_id_connectivity
  tenant_id       = var.tenant_id
}

provider "azurerm" {
  partner_id = "ca4078f8-9bc4-471b-ab5b-3af6b86a42c8"
  alias      = "management"
  features {}
  subscription_id = var.subscription_id_management == null ? data.azurerm_client_config.current.subscription_id : var.subscription_id_management
  tenant_id       = var.tenant_id
}

provider "azurerm" {
  partner_id = "ca4078f8-9bc4-471b-ab5b-3af6b86a42c8"
  alias      = "identity"
  features {}
  subscription_id = var.subscription_id_identity == null ? data.azurerm_client_config.current.subscription_id : var.subscription_id_identity
  tenant_id       = var.tenant_id
}

data "azurerm_client_config" "current" {}
