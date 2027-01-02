# Offline E2E Terraform plan tests for AKS Landing Zone and Data & Analytics Landing Zone blueprints using mock providers.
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
mock_provider "time" {}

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

run "aks_landing_zone_complete_plan" {
  command = plan

  variables {
    landingzone = {
      backend_type = "azurerm"
      level        = "level4"
      key          = "aks_demo_level4"
      tfstates     = {}
    }

    resource_groups = {
      aks_demo = {
        name   = "aks-demo"
        region = "region1"
      }
    }

    managed_identities = {
      aks_workload_uami = {
        name               = "aks-workload-uami"
        resource_group_key = "aks_demo"
        region             = "region1"
        isolation_scope    = "Regional"
      }
    }

    vnets = {
      spoke_aks = {
        resource_group_key = "aks_demo"
        region             = "region1"
        vnet = {
          name                           = "spoke-aks"
          address_space                  = ["10.40.0.0/22"]
          private_endpoint_vnet_policies = "Basic"
        }
        specialsubnets = {}
        subnets = {
          aks_nodes = {
            name = "snet-aks-nodes"
            cidr = ["10.40.0.0/23"]
          }
          private_endpoints = {
            name                                          = "snet-pe"
            cidr                                          = ["10.40.2.0/24"]
            private_endpoint_network_policies             = "Disabled"
            private_link_service_network_policies_enabled = true
          }
        }
      }
    }

    aks_clusters = {
      aks_demo = {
        name                          = "aks-demo"
        resource_group_key            = "aks_demo"
        node_resource_group_name      = "aks-demo-nodes"
        dns_prefix                    = "aksdemo"
        private_cluster_enabled       = true
        sku_tier                      = "Standard"
        oidc_issuer_enabled           = true
        workload_identity_enabled     = true
        ai_toolchain_operator_enabled = true

        identity = {
          type = "SystemAssigned"
        }

        bootstrap_profile = {
          artifact_source = "Direct"
        }

        vnet = {
          key = "spoke_aks"
        }

        default_node_pool = {
          name                 = "system"
          vm_size              = "Standard_D4s_v5"
          subnet_key           = "aks_nodes"
          auto_scaling_enabled = true
          min_count            = 2
          max_count            = 4
          node_count           = 2
          zones                = ["1", "2", "3"]
        }

        node_pools = {
          workload = {
            name                 = "workload"
            vm_size              = "Standard_D4s_v5"
            subnet_key           = "aks_nodes"
            auto_scaling_enabled = true
            min_count            = 1
            max_count            = 5
            node_count           = 1
            zones                = ["1", "2", "3"]
          }
        }

        network_profile = {
          network_plugin      = "azure"
          network_plugin_mode = "overlay"
          outbound_type       = "userDefinedRouting"
        }
      }
    }

    azure_container_registries = {
      aks_acr = {
        name                          = "acraksdemo"
        resource_group_key            = "aks_demo"
        sku                           = "Premium"
        admin_enabled                 = false
        public_network_access_enabled = false
        export_policy_enabled         = false
        zone_redundancy_enabled       = true
        quarantine_policy_enabled     = true
        role_assignment_mode          = "AbacRepositoryPermissions"
        retention_policy_in_days      = 30

        private_endpoints = {
          registry_pe = {
            name               = "pe-acr-aks-demo"
            resource_group_key = "aks_demo"
            vnet_key           = "spoke_aks"
            subnet_key         = "private_endpoints"

            private_service_connection = {
              name                 = "psc-acr-aks-demo"
              is_manual_connection = false
              subresource_names    = ["registry"]
            }
          }
        }
      }
    }

    keyvaults = {
      aks_kv = {
        name                          = "kv-aks-demo"
        resource_group_key            = "aks_demo"
        sku_name                      = "standard"
        rbac_authorization_enabled    = true
        purge_protection_enabled      = true
        soft_delete_retention_days    = 90
        public_network_access_enabled = false

        network = {
          default_action = "Deny"
          bypass         = "AzureServices"
        }

        private_endpoints = {
          kv_pe = {
            name               = "pe-kv-aks-demo"
            resource_group_key = "aks_demo"
            vnet_key           = "spoke_aks"
            subnet_key         = "private_endpoints"

            private_service_connection = {
              name                 = "psc-kv-aks-demo"
              is_manual_connection = false
              subresource_names    = ["vault"]
            }
          }
        }
      }
    }

    role_mapping = {
      built_in_role_mapping = {
        azure_container_registries = {
          aks_acr = {
            "AcrPull" = {
              aks_clusters = {
                keys = ["aks_demo"]
              }
            }
          }
        }
        keyvaults = {
          aks_kv = {
            "Key Vault Secrets User" = {
              managed_identities = {
                keys = ["aks_workload_uami"]
              }
            }
          }
        }
      }
    }
  }
}

run "data_landing_zone_complete_plan" {
  command = plan

  variables {
    landingzone = {
      backend_type = "azurerm"
      level        = "level4"
      key          = "data_demo_level4"
      tfstates     = {}
    }

    resource_groups = {
      data_demo = {
        name   = "data-demo"
        region = "region1"
      }
    }

    managed_identities = {
      data_engineer_uami = {
        name               = "data-engineer-uami"
        resource_group_key = "data_demo"
        region             = "region1"
        isolation_scope    = "Regional"
      }
    }

    vnets = {
      spoke_data = {
        resource_group_key = "data_demo"
        region             = "region1"
        vnet = {
          name                           = "spoke-data"
          address_space                  = ["10.50.0.0/22"]
          private_endpoint_vnet_policies = "Basic"
        }
        specialsubnets = {}
        subnets = {
          dbw_public = {
            name = "snet-dbw-public"
            cidr = ["10.50.0.0/24"]
            delegation = {
              name               = "databricks-host"
              service_delegation = "Microsoft.Databricks/workspaces"
              actions = [
                "Microsoft.Network/virtualNetworks/subnets/join/action",
                "Microsoft.Network/virtualNetworks/subnets/prepareNetworkPolicies/action",
                "Microsoft.Network/virtualNetworks/subnets/unprepareNetworkPolicies/action"
              ]
            }
          }
          dbw_private = {
            name = "snet-dbw-private"
            cidr = ["10.50.1.0/24"]
            delegation = {
              name               = "databricks-container"
              service_delegation = "Microsoft.Databricks/workspaces"
              actions = [
                "Microsoft.Network/virtualNetworks/subnets/join/action",
                "Microsoft.Network/virtualNetworks/subnets/prepareNetworkPolicies/action",
                "Microsoft.Network/virtualNetworks/subnets/unprepareNetworkPolicies/action"
              ]
            }
          }
          private_endpoints = {
            name                                          = "snet-pe"
            cidr                                          = ["10.50.2.0/24"]
            private_endpoint_network_policies             = "Disabled"
            private_link_service_network_policies_enabled = true
          }
        }
      }
    }

    storage_accounts = {
      data_lake = {
        name                     = "stdatademodatalake"
        resource_group_key       = "data_demo"
        account_kind             = "StorageV2"
        account_tier             = "Standard"
        account_replication_type = "ZRS"
        is_hns_enabled           = true
        min_tls_version          = "TLS1_2"
        public_network_access    = "Disabled"
        allowed_copy_scope       = "AAD"

        network = {
          default_action = "Deny"
          bypass         = ["AzureServices"]
        }

        private_endpoints = {
          dfs_pe = {
            name               = "pe-stg-data-demo-dfs"
            resource_group_key = "data_demo"
            vnet_key           = "spoke_data"
            subnet_key         = "private_endpoints"

            private_service_connection = {
              name                 = "psc-stg-data-demo-dfs"
              is_manual_connection = false
              subresource_names    = ["dfs"]
            }
          }
          blob_pe = {
            name               = "pe-stg-data-demo-blob"
            resource_group_key = "data_demo"
            vnet_key           = "spoke_data"
            subnet_key         = "private_endpoints"

            private_service_connection = {
              name                 = "psc-stg-data-demo-blob"
              is_manual_connection = false
              subresource_names    = ["blob"]
            }
          }
        }
      }
    }

    data_factory = {
      adf_demo = {
        name                   = "adf-data-demo"
        resource_group_key     = "data_demo"
        region                 = "region1"
        public_network_enabled = false

        identity = {
          type = "SystemAssigned"
        }

        private_endpoints = {
          adf_pe = {
            name               = "pe-adf-data-demo"
            resource_group_key = "data_demo"
            region             = "region1"
            vnet_key           = "spoke_data"
            subnet_key         = "private_endpoints"

            private_service_connection = {
              name                 = "psc-adf-data-demo"
              is_manual_connection = false
              subresource_names    = ["dataFactory"]
            }
          }
        }
      }
    }

    databricks_workspaces = {
      dbw_demo = {
        name                                  = "dbw-data-demo"
        resource_group_key                    = "data_demo"
        sku                                   = "premium"
        public_network_access_enabled         = false
        network_security_group_rules_required = "NoAzureDatabricksRules"

        custom_parameters = {
          no_public_ip       = true
          vnet_key           = "spoke_data"
          public_subnet_key  = "dbw_public"
          private_subnet_key = "dbw_private"
        }
      }
    }

    keyvaults = {
      data_kv = {
        name                          = "kv-data-demo"
        resource_group_key            = "data_demo"
        sku_name                      = "standard"
        rbac_authorization_enabled    = true
        purge_protection_enabled      = true
        soft_delete_retention_days    = 90
        public_network_access_enabled = false

        network = {
          default_action = "Deny"
          bypass         = "AzureServices"
        }

        private_endpoints = {
          kv_pe = {
            name               = "pe-kv-data-demo"
            resource_group_key = "data_demo"
            vnet_key           = "spoke_data"
            subnet_key         = "private_endpoints"

            private_service_connection = {
              name                 = "psc-kv-data-demo"
              is_manual_connection = false
              subresource_names    = ["vault"]
            }
          }
        }
      }
    }

    role_mapping = {
      built_in_role_mapping = {
        storage_accounts = {
          data_lake = {
            "Storage Blob Data Contributor" = {
              managed_identities = {
                keys = ["data_engineer_uami"]
              }
            }
          }
        }
        keyvaults = {
          data_kv = {
            "Key Vault Secrets User" = {
              managed_identities = {
                keys = ["data_engineer_uami"]
              }
            }
          }
        }
      }
    }
  }
}
