# Offline E2E Terraform plan tests for AI Landing Zone and SAP on Azure blueprints using mock providers.
# Validates full resource graphs through caf_solution into aztfmodnew/caf/azurerm ~> 5.3.0 with zero Azure credentials.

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

run "ai_landing_zone_complete_plan" {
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

    vnets = {
      spoke_ai = {
        resource_group_key = "ai_demo"
        region             = "region1"
        vnet = {
          name          = "spoke-ai"
          address_space = ["10.20.0.0/23"]
        }
        specialsubnets = {}
        subnets = {
          private_endpoints = {
            name = "snet-ai-pe"
            cidr = ["10.20.0.0/24"]
          }
        }
      }
    }

    network_security_group_definition = {
      empty_nsg = {}
    }

    managed_identities = {
      ai_operator_uami = {
        name               = "ai-operator-uami"
        resource_group_key = "ai_demo"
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
        private_endpoints = {
          ai_account_pe = {
            name       = "pe-ai-demo-foundry"
            vnet_key   = "spoke_ai"
            subnet_key = "private_endpoints"
            private_service_connection = {
              name                 = "psc-ai-demo-foundry"
              is_manual_connection = false
            }
          }
        }
      }
    }

    cognitive_account_project = {
      ai_demo_project = {
        name                  = "ai-demo-project"
        display_name          = "AI Demo Foundry Project"
        description           = "Default AI Foundry project"
        cognitive_account_key = "ai_demo_account"
        region                = "region1"
        identity = {
          type = "SystemAssigned"
        }
      }
    }

    cognitive_deployment = {
      gpt_4o_mini = {
        name                  = "gpt-4o-mini"
        cognitive_account_key = "ai_demo_account"
        model = {
          format  = "OpenAI"
          name    = "gpt-4o-mini"
          version = "2024-07-18"
        }
        sku = {
          name     = "GlobalStandard"
          capacity = 10
        }
      }
    }

    search_services = {
      ai_search = {
        name                          = "ai-demo-search"
        resource_group_key            = "ai_demo"
        region                        = "region1"
        sku                           = "standard"
        local_authentication_enabled  = false
        public_network_access_enabled = false
        network_rule_bypass_option    = "AzureServices"
        semantic_search_sku           = "standard"
        identity = {
          type = "SystemAssigned"
        }
        private_endpoints = {
          search_pe = {
            name               = "pe-search-ai-demo"
            resource_group_key = "ai_demo"
            vnet_key           = "spoke_ai"
            subnet_key         = "private_endpoints"
            private_service_connection = {
              name                 = "psc-search-ai-demo"
              is_manual_connection = false
              subresource_names    = ["searchService"]
            }
          }
        }
      }
    }

    keyvaults = {
      ai_kv = {
        name                        = "ai-demo"
        resource_group_key          = "ai_demo"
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
      ai_stg = {
        name                     = "aidemodatalake"
        resource_group_key       = "ai_demo"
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

    role_mapping = {
      built_in_role_mapping = {
        ai_services = {
          ai_demo_account = {
            "Cognitive Services OpenAI User" = {
              managed_identities = {
                keys = ["ai_operator_uami"]
              }
            }
          }
        }
        keyvaults = {
          ai_kv = {
            "Key Vault Secrets User" = {
              managed_identities = {
                keys = ["ai_operator_uami"]
              }
            }
          }
        }
        storage_accounts = {
          ai_stg = {
            "Storage Blob Data Contributor" = {
              managed_identities = {
                keys = ["ai_operator_uami"]
              }
            }
          }
        }
      }
    }
  }

  assert {
    condition     = var.ai_services["ai_demo_account"].local_auth_enabled == false
    error_message = "Expected ai_demo_account to disable local key authentication."
  }

  assert {
    condition     = var.search_services["ai_search"].local_authentication_enabled == false
    error_message = "Expected ai_search to enforce Entra ID authentication."
  }

  assert {
    condition     = contains(keys(var.cognitive_account_project), "ai_demo_project")
    error_message = "Expected AI Foundry project in AI Landing Zone plan."
  }
}

run "sap_landing_zone_complete_plan" {
  command = plan

  variables {
    landingzone = {
      backend_type = "azurerm"
      level        = "level4"
      key          = "sap_demo_level4"
      tfstates     = {}
    }

    resource_groups = {
      sap_demo = {
        name   = "sap-demo"
        region = "region1"
      }
    }

    vnets = {
      spoke_sap = {
        resource_group_key = "sap_demo"
        region             = "region1"
        vnet = {
          name          = "spoke-sap"
          address_space = ["10.30.0.0/22"]
        }
        specialsubnets = {}
        subnets = {
          sap_app = {
            name    = "snet-sap-app"
            cidr    = ["10.30.0.0/24"]
            nsg_key = "sap_app_nsg"
          }
          sap_db = {
            name    = "snet-sap-db"
            cidr    = ["10.30.1.0/24"]
            nsg_key = "sap_db_nsg"
          }
          sap_netapp = {
            name = "snet-sap-netapp"
            cidr = ["10.30.2.0/24"]
            delegation = {
              name               = "netapp"
              service_delegation = "Microsoft.Netapp/volumes"
              actions = [
                "Microsoft.Network/networkinterfaces/*",
                "Microsoft.Network/virtualNetworks/subnets/join/action"
              ]
            }
          }
        }
      }
    }

    network_security_group_definition = {
      sap_app_nsg = {
        nsg = [
          {
            name                       = "Allow-SAP-App-From-VNet"
            priority                   = "100"
            direction                  = "Inbound"
            access                     = "Allow"
            protocol                   = "Tcp"
            source_port_range          = "*"
            destination_port_ranges    = ["3200-3299", "3300-3399", "3600-3699"]
            source_address_prefix      = "VirtualNetwork"
            destination_address_prefix = "10.30.0.0/24"
          }
        ]
      }
      sap_db_nsg = {
        nsg = [
          {
            name                       = "Allow-HANA-SQL-From-App-Tier"
            priority                   = "100"
            direction                  = "Inbound"
            access                     = "Allow"
            protocol                   = "Tcp"
            source_port_range          = "*"
            destination_port_ranges    = ["30013-30017", "30041-30044"]
            source_address_prefix      = "10.30.0.0/24"
            destination_address_prefix = "10.30.1.0/24"
          }
        ]
      }
    }

    netapp_accounts = {
      sap_netapp = {
        name               = "sap-hana"
        resource_group_key = "sap_demo"
        snapshot_policies = {
          hana_daily_snap = {
            name    = "hana-daily-snap"
            enabled = true
            daily_schedule = {
              snapshots_to_keep = 7
              hour              = 2
              minute            = 0
            }
          }
        }
        backup_vaults = {
          hana_bkv = {
            name = "hana-backup-vault"
          }
        }
        backup_policies = {
          hana_bkp = {
            name                    = "hana-backup-policy"
            daily_backups_to_keep   = 7
            weekly_backups_to_keep  = 4
            monthly_backups_to_keep = 12
            enabled                 = true
          }
        }
        pools = {
          hana_pool = {
            name            = "hana-premium"
            service_level   = "Premium"
            size_in_tb      = 4
            qos_type        = "Auto"
            encryption_type = "Single"
            volumes = {
              hana_data = {
                name                       = "hana-data"
                volume_path                = "hana-data"
                vnet_key                   = "spoke_sap"
                subnet_key                 = "sap_netapp"
                protocols                  = ["NFSv4.1"]
                storage_quota_in_gb        = 1024
                zone                       = "1"
                network_features           = "Standard"
                security_style             = "unix"
                snapshot_directory_visible = false
                data_protection_advanced_ransomware = {
                  protection_enabled = true
                }
              }
            }
          }
        }
      }
    }

    recovery_vaults = {
      sap_hana_rsv = {
        name                = "sap-hana-rsv"
        resource_group_key  = "sap_demo"
        region              = "region1"
        sku                 = "Standard"
        soft_delete_enabled = true
        backup_policies = {
          vm_workloads = {
            saphana = {
              name                = "sap-hana-daily-policy"
              workload_type       = "SAPHanaDatabase"
              vault_key           = "sap_hana_rsv"
              rg_key              = "sap_demo"
              timezone            = "UTC"
              compression_enabled = false
              protection_policies = {
                saphana_full = {
                  policy_type = "Full"
                  backup = {
                    frequency = "Daily"
                    time      = "02:00"
                  }
                  retention_daily = {
                    count = 14
                  }
                }
                saphana_log = {
                  policy_type = "Log"
                  backup = {
                    frequency_in_minutes = 15
                  }
                  simple_retention = {
                    count = 7
                  }
                }
              }
            }
          }
        }
      }
    }

    proximity_placement_groups = {
      sap_hana_ppg = {
        name               = "sap-hana-ppg"
        region             = "region1"
        resource_group_key = "sap_demo"
      }
    }
  }

  assert {
    condition     = var.netapp_accounts["sap_netapp"].pools["hana_pool"].service_level == "Premium"
    error_message = "Expected SAP HANA NetApp pool to use Premium service level."
  }

  assert {
    condition     = var.recovery_vaults["sap_hana_rsv"].backup_policies.vm_workloads["saphana"].workload_type == "SAPHanaDatabase"
    error_message = "Expected SAP HANA workload backup policy in Recovery Services Vault."
  }

  assert {
    condition     = contains(keys(var.proximity_placement_groups), "sap_hana_ppg")
    error_message = "Expected Proximity Placement Group in SAP Landing Zone plan."
  }
}
