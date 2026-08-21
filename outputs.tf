output "id" {
  description = "The Azure Resource ID of the API Management API."
  value       = azurerm_api_management_api.this.id
}

output "name" {
  description = "The name (identifier) of the API."
  value       = azurerm_api_management_api.this.name
}

output "is_current" {
  description = "Whether this revision is the current revision of the API."
  value       = azurerm_api_management_api.this.is_current
}

output "is_online" {
  description = "Whether the API is online and reachable via the gateway."
  value       = azurerm_api_management_api.this.is_online
}

output "api_management_api_diagnostic_ids" {
  description = "Map of diagnostic key to its Azure Resource ID."
  value       = { for k, r in azurerm_api_management_api_diagnostic.diagnostic : k => r.id }
}

output "api_management_api_policy_ids" {
  description = "Map of policy key to its Azure Resource ID."
  value       = { for k, r in azurerm_api_management_api_policy.policy : k => r.id }
}

output "api_management_api_release_ids" {
  description = "Map of release key to its Azure Resource ID."
  value       = { for k, r in azurerm_api_management_api_release.release : k => r.id }
}

output "api_management_api_schema_ids" {
  description = "Map of schema key to its Azure Resource ID."
  value       = { for k, r in azurerm_api_management_api_schema.schema : k => r.id }
}

output "api_management_api_tag_ids" {
  description = "Map of tag key to its Azure Resource ID."
  value       = { for k, r in azurerm_api_management_api_tag.tag : k => r.id }
}

output "api_management_api_tag_description_ids" {
  description = "Map of tag-description key to its Azure Resource ID."
  value       = { for k, r in azurerm_api_management_api_tag_description.tag_description : k => r.id }
}

output "api_management_api_version_set_ids" {
  description = "Map of version-set key to its Azure Resource ID."
  value       = { for k, r in azurerm_api_management_api_version_set.version_set : k => r.id }
}
