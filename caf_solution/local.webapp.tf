locals {
  webapp = merge(
    var.webapp,
    {
      app_service_environments                       = var.app_service_environments
      app_service_environments_v3                    = var.app_service_environments_v3
      app_service_plans                              = var.app_service_plans
      app_services                                   = var.app_services
      azurerm_application_insights                   = var.azurerm_application_insights
      azurerm_application_insights_web_test          = var.azurerm_application_insights_web_test
      azurerm_application_insights_standard_web_test = var.azurerm_application_insights_standard_web_test
      function_apps                                  = var.function_apps
      linux_function_apps                            = var.linux_function_apps
      linux_web_apps                                 = var.linux_web_apps
      service_plans                                  = var.service_plans
      static_sites                                   = var.static_sites
      windows_function_apps                          = var.windows_function_apps
      windows_web_apps                               = var.windows_web_apps
      azurerm_application_insights_analytics_item = var.azurerm_application_insights_analytics_item
      azurerm_application_insights_api_key = var.azurerm_application_insights_api_key
      azurerm_application_insights_smart_detection_rule = var.azurerm_application_insights_smart_detection_rule
      azurerm_application_insights_workbook = var.azurerm_application_insights_workbook
      azurerm_application_insights_workbook_template = var.azurerm_application_insights_workbook_template
    }
  )
}
