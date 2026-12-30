locals {
  cognitive_services = merge(
    var.cognitive_services,
    {
      cognitive_services_account = var.cognitive_services_account
      ai_services = var.ai_services
      cognitive_account_customer_managed_key = var.cognitive_account_customer_managed_key
      cognitive_account_project = var.cognitive_account_project
      cognitive_deployment = var.cognitive_deployment
    }
  )
}
