locals {
  data_factory = {
    data_factory                                 = var.data_factory
    data_factory_integration_runtime_azure_ssis  = var.data_factory_integration_runtime_azure_ssis
    data_factory_integration_runtime_self_hosted = var.data_factory_integration_runtime_self_hosted
    data_factory_pipeline                        = var.data_factory_pipeline
    data_factory_trigger_schedule                = var.data_factory_trigger_schedule
    datasets = {
      azure_blob       = merge(try(var.datasets.azure_blob, {}), try(var.data_factory_datasets.azure_blob, {}), var.data_factory_dataset_azure_blob)
      cosmosdb_sqlapi  = merge(try(var.datasets.cosmosdb_sqlapi, {}), try(var.data_factory_datasets.cosmosdb_sqlapi, {}), var.data_factory_dataset_cosmosdb_sqlapi)
      delimited_text   = merge(try(var.datasets.delimited_text, {}), try(var.data_factory_datasets.delimited_text, {}), var.data_factory_dataset_delimited_text)
      http             = merge(try(var.datasets.http, {}), try(var.data_factory_datasets.http, {}), var.data_factory_dataset_http)
      json             = merge(try(var.datasets.json, {}), try(var.data_factory_datasets.json, {}), var.data_factory_dataset_json)
      mysql            = merge(try(var.datasets.mysql, {}), try(var.data_factory_datasets.mysql, {}), var.data_factory_dataset_mysql)
      postgresql       = merge(try(var.datasets.postgresql, {}), try(var.data_factory_datasets.postgresql, {}), var.data_factory_dataset_postgresql)
      sql_server_table = merge(try(var.datasets.sql_server_table, {}), try(var.data_factory_datasets.sql_server_table, {}), var.data_factory_dataset_sql_server_table)
    }
    linked_services = {
      azure_blob_storage = merge(try(var.linked_services.azure_blob_storage, {}), try(var.data_factory_linked_services.azure_blob_storage, {}), var.data_factory_linked_services_azure_blob_storages, var.data_factory_linked_service_azure_blob_storage)
      azure_databricks   = merge(try(var.data_factory_linked_services.azure_databricks, {}), try(var.data_factory_linked_services.azure_databricks, var.data_factory_linked_service_azure_databricks))
      cosmosdb           = merge(try(var.data_factory_linked_services.cosmosdb, {}), try(var.data_factory_linked_services.cosmosdb, {}), var.data_factory_linked_service_cosmosdb)
      key_vault          = var.data_factory_linked_service_key_vaults
      mysql              = merge(try(var.data_factory_linked_services.mysql, {}), try(var.data_factory_linked_services.mysql, {}), var.data_factory_linked_service_mysql)
      postgresql         = merge(try(var.data_factory_linked_services.postgresql, {}), try(var.data_factory_linked_services.postgresql, {}), var.data_factory_linked_service_postgresql)
      sql_server         = merge(try(var.data_factory_linked_services.sql_server, {}), try(var.data_factory_linked_services.sql_server, {}), var.data_factory_linked_service_sql_server)
      web                = merge(try(var.data_factory_linked_services.web, {}), try(var.data_factory_linked_services.web, {}), var.data_factory_linked_service_web)
    }
  }
}
