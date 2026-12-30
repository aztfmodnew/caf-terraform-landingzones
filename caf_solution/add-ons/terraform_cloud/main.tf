terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 4.0.0"
    }
    azuread = {
      source  = "hashicorp/azuread"
      version = ">= 2.0.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
    null = {
      source  = "hashicorp/null"
      version = "~> 3.2"
    }
    external = {
      source  = "hashicorp/external"
      version = "~> 2.3"
    }
    tfe = {
      source  = "hashicorp/tfe"
      version = ">= 0.50.0"
    }
  }
  required_version = ">= 1.8.0"
}

provider "azurerm" {
  features {
    key_vault {
      purge_soft_delete_on_destroy = true
    }
  }
}

data "azurerm_client_config" "current" {}


locals {

  # Update the tfstates map
  tfstates = merge(
    tomap(
      {
        (var.landingzone.key) = local.backend["tfc"]
      }
    )
    ,
  )


  backend = {
    tfc = {
      level           = var.landingzone.level,
      tenant_id       = data.azurerm_client_config.current.tenant_id,
      subscription_id = data.azurerm_client_config.current.subscription_id
    }
  }
}