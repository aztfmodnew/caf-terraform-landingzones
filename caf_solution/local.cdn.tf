locals {
  cdn = merge(
    var.cdn,
    {
      cdn_frontdoor_profiles = var.cdn_frontdoor_profiles
    }
  )
}
