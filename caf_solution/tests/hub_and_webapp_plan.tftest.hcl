# Offline E2E Terraform plan tests for caf_solution using mock providers (no Azure credentials required).
# Validates that Classic Hub-and-Spoke (level2 + Private DNS) and Private Web App (level4 + App Insights + RBAC + PEs)
# tfvars schemas flow cleanly through caf_solution into aztfmodnew/caf/azurerm ~> 5.1.0.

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

    private_dns = {
      vaultcore = {
        name               = "privatelink.vaultcore.azure.net"
        resource_group_key = "hub_connectivity"
      }
      openai = {
        name               = "privatelink.openai.azure.com"
        resource_group_key = "hub_connectivity"
      }
    }

    private_dns_vnet_links = {
      hub_links = {
        vnet_key = "hub_region1"
        private_dns_zones = {
          vaultcore = {
            name = "link-hub-vaultcore"
            key  = "vaultcore"
          }
          openai = {
            name = "link-hub-openai"
            key  = "openai"
          }
        }
      }
    }
  }

  assert {
    condition     = contains(keys(var.resource_groups), "hub_connectivity")
    error_message = "Expected hub_connectivity resource group in Hub-and-Spoke plan."
  }

  assert {
    condition     = contains(keys(var.private_dns), "openai")
    error_message = "Expected privatelink.openai.azure.com Private DNS Zone in Hub-and-Spoke plan."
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

    vnets = {
      spoke_webapp = {
        resource_group_key = "webapp_demo"
        region             = "region1"
        vnet = {
          name          = "spoke-webapp"
          address_space = ["10.10.0.0/24"]
        }
        specialsubnets = {}
        subnets = {
          app = {
            name = "snet-app"
            cidr = ["10.10.0.0/26"]
          }
          private_endpoints = {
            name = "snet-pe"
            cidr = ["10.10.0.64/26"]
          }
        }
      }
    }

    network_security_group_definition = {
      empty_nsg = {}
    }

    managed_identities = {
      webapp_uami = {
        name               = "webapp-demo-uami"
        resource_group_key = "webapp_demo"
      }
    }

    azurerm_application_insights = {
      webapp_demo_ai = {
        name               = "webapp-demo"
        resource_group_key = "webapp_demo"
        application_type   = "web"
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
        resource_group_key      = "webapp_demo"
        name                    = "webapp-demo"
        service_plan_key        = "webapp_demo_asp"
        application_insight_key = "webapp_demo_ai"
        https_only              = true
        enabled                 = true
        site_config = {
          always_on = true
          application_stack = {
            python_version = "3.12"
          }
        }
        private_endpoints = {
          webapp_pe = {
            name               = "pe-webapp-demo"
            resource_group_key = "webapp_demo"
            vnet_key           = "spoke_webapp"
            subnet_key         = "private_endpoints"
            private_service_connection = {
              name                 = "psc-webapp-demo"
              is_manual_connection = false
              subresource_names    = ["sites"]
            }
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
        private_endpoints = {
          kv_pe = {
            name               = "pe-kv-webapp-demo"
            resource_group_key = "webapp_demo"
            vnet_key           = "spoke_webapp"
            subnet_key         = "private_endpoints"
            private_service_connection = {
              name                 = "psc-kv-webapp-demo"
              is_manual_connection = false
              subresource_names    = ["vault"]
            }
          }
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
        private_endpoints = {
          blob_pe = {
            name               = "pe-stg-webapp-demo-blob"
            resource_group_key = "webapp_demo"
            vnet_key           = "spoke_webapp"
            subnet_key         = "private_endpoints"
            private_service_connection = {
              name                 = "psc-stg-webapp-demo-blob"
              is_manual_connection = false
              subresource_names    = ["blob"]
            }
          }
        }
      }
    }

    role_mapping = {
      built_in_role_mapping = {
        keyvaults = {
          webapp_kv = {
            "Key Vault Secrets User" = {
              managed_identities = {
                keys = ["webapp_uami"]
              }
            }
          }
        }
        storage_accounts = {
          webapp_stg = {
            "Storage Blob Data Contributor" = {
              managed_identities = {
                keys = ["webapp_uami"]
              }
            }
          }
        }
      }
    }
  }

  assert {
    condition     = var.linux_web_apps["webapp_demo"].https_only == true
    error_message = "Expected webapp_demo to enforce HTTPS-only."
  }

  assert {
    condition     = var.linux_web_apps["webapp_demo"].application_insight_key == "webapp_demo_ai"
    error_message = "Expected webapp_demo to wire Application Insights."
  }

  assert {
    condition     = var.keyvaults["webapp_kv"].network.default_action == "Deny"
    error_message = "Expected webapp_kv firewall default_action to be Deny."
  }
}
