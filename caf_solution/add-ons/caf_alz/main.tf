terraform {
  required_version = ">= 1.12.0, < 2.0.0"

  required_providers {
    alz = {
      source  = "Azure/alz"
      version = "~> 0.21"
    }
    azapi = {
      source  = "azure/azapi"
      version = "~> 2.14.0"
    }
  }
}

provider "azapi" {}

provider "alz" {
  library_overwrite_enabled = true
  library_references = concat(
    [
      {
        path = "platform/alz"
        ref  = var.alz_library_ref
      }
    ],
    var.governance_mode == "terraform_alz" && var.enable_amba ? [
      {
        path = "platform/amba"
        ref  = var.amba_library_ref
      }
    ] : [],
    [
      {
        custom_url = "${path.module}/lib"
      }
    ],
    var.extra_library_references
  )
}

data "azapi_client_config" "current" {}
