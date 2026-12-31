output "management_group_resource_ids" {
  description = "Map of Management Group keys to their Azure Resource IDs."
  value       = module.alz.management_group_resource_ids
}

output "governance_mode" {
  description = "Active governance mode ('terraform_alz' or 'epac')."
  value       = var.governance_mode
}

output "architecture_name" {
  description = "Effective ALZ architecture definition deployed."
  value       = local.effective_architecture_name
}
