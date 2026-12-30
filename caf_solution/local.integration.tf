locals {
  integration = merge(
    var.integration,
    {
      api_center = var.api_center
    }
  )
}
