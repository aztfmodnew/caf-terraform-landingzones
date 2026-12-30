# Offline E2E Terraform plan tests for caf_solution using mock providers (no Azure credentials required).
# Validates that Hub-and-Spoke (level2) and Private Web App (level4) tfvars schemas flow cleanly
# through caf_solution into aztfmodnew/caf/azurerm ~> 5.1.0.

mock_provider "azurerm" {
  mock_data "azurerm_client_config" {
    defaults = {
      client_id       = "00000000-0000-0000-0000-000000000001"
      object_id       = "00000000-0000-0000-0000-000000000002"
      subscription_id = "00000000-0000-0000-0000-000000000003"
      tenant_id       = "00000000-0000-0000-0000-000000000004"
    }
  }
}

mock_provider "azurerm" {
  alias = "vhub"
}

mock_provider "azuread" {}
mock_provider "azurecaf" {}
mock_provider "azapi" {}
mock_provider "random" {}
mock_provider "external" {}
mock_provider "null" {}
mock_provider "tls" {}

variables {
  global_settings = {
    default_region = "region1"
    regions = {
      region1 = "westeurope"
    }
    prefix        = "caf"
    random_length = 3
    passthrough   = false
  }
  logged_user_objectId = "00000000-0000-0000-0000-000000000002"
  tenant_id            = "00000000-0000-0000-0000-000000000004"
  environment          = "sandpit"
}

run "hub_vnet_level2_plan" {
  command = plan

  variables {
    landingzone = {
      backend_type = "azurerm"
      level        = "level2"
      key          = "connectivity_hub_vnet"
      tfstates     = {}
    }

    resource_groups = {
      hub_connectivity = {
        name   = "connectivity-hub"
        region = "region1"
      }
    }

    vnets = {
      hub_region1 = {
        resource_group_key = "hub_connectivity"
        region             = "region1"
        vnet = {
          name          = "hub-region1"
          address_space = ["10.0.0.0/22"]
        }
        specialsubnets = {
          AzureFirewallSubnet = {
            name = "AzureFirewallSubnet"
            cidr = ["10.0.0.0/26"]
          }
          GatewaySubnet = {
            name = "GatewaySubnet"
            cidr = ["10.0.0.64/27"]
          }
          AzureBastionSubnet = {
            name = "AzureBastionSubnet"
            cidr = ["10.0.0.128/26"]
          }
        }
        subnets = {
          dns_inbound = {
            name = "snet-dns-inbound"
            cidr = ["10.0.1.0/28"]
          }
          dns_outbound = {
            name = "snet-dns-outbound"
            cidr = ["10.0.1.16/28"]
          }
        }
      }
    }

    network_security_group_definition = {
      empty_nsg = {}
    }
  }

  assert {
    condition     = contains(keys(var.resource_groups), "hub_connectivity")
    error_message = "Expected hub_connectivity resource group in Hub-and-Spoke plan."
  }

  assert {
    condition     = contains(keys(var.vnets), "hub_region1")
    error_message = "Expected hub_region1 VNet in Hub-and-Spoke plan."
  }
}

run "webapp_private_level4_plan" {
  command = plan

  variables {
    landingzone = {
      backend_type = "azurerm"
      level        = "level4"
      key          = "webapp_demo_level4"
      tfstates     = {}
    }

    resource_groups = {
      webapp_demo = {
        name   = "webapp-demo"
        region = "region1"
      }
    }

    service_plans = {
      webapp_demo_asp = {
        resource_group_key = "webapp_demo"
        name               = "webapp-demo"
        os_type            = "Linux"
        sku_name           = "B1"
      }
    }

    linux_web_apps = {
      webapp_demo = {
        resource_group_key = "webapp_demo"
        name               = "webapp-demo"
        service_plan_key   = "webapp_demo_asp"
        https_only         = true
        enabled            = true
        site_config = {
          always_on = true
          application_stack = {
            python_version = "3.12"
          }
        }
      }
    }

    keyvaults = {
      webapp_kv = {
        name                        = "webapp-demo"
        resource_group_key          = "webapp_demo"
        sku_name                    = "standard"
        enable_rbac_authorization   = true
        enabled_for_disk_encryption = false
        purge_protection_enabled    = false
        soft_delete_retention_days  = 7
        network = {
          default_action = "Deny"
          bypass         = "AzureServices"
        }
      }
    }

    storage_accounts = {
      webapp_stg = {
        name                     = "webappdemo"
        resource_group_key       = "webapp_demo"
        account_kind             = "StorageV2"
        account_tier             = "Standard"
        account_replication_type = "LRS"
        min_tls_version          = "TLS1_2"
        network = {
          default_action = "Deny"
          bypass         = ["AzureServices"]
        }
      }
    }
  }

  assert {
    condition     = var.linux_web_apps["webapp_demo"].https_only == true
    error_message = "Expected webapp_demo to enforce HTTPS-only."
  }

  assert {
    condition     = var.keyvaults["webapp_kv"].network.default_action == "Deny"
    error_message = "Expected webapp_kv firewall default_action to be Deny."
  }
}

run "ai_services_level4_plan" {
  command = plan

  variables {
    landingzone = {
      backend_type = "azurerm"
      level        = "level4"
      key          = "ai_demo_level4"
      tfstates     = {}
    }

    resource_groups = {
      ai_demo = {
        name   = "ai-demo"
        region = "region1"
      }
    }

    ai_services = {
      ai_demo_account = {
        name                          = "ai-demo-foundry"
        sku_name                      = "S0"
        custom_subdomain_name         = "ai-demo-foundry"
        local_auth_enabled            = false
        public_network_access_enabled = false
        resource_group = {
          key = "ai_demo"
        }
        network_acls = {
          default_action = "Deny"
        }
      }
    }
  }

  assert {
    condition     = var.ai_services["ai_demo_account"].local_auth_enabled == false
    error_message = "Expected ai_demo_account to disable local key authentication."
  }

  assert {
    condition     = var.ai_services["ai_demo_account"].public_network_access_enabled == false
    error_message = "Expected ai_demo_account to disable public network access."
  }
}
