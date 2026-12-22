output "acr_id" { value = azurerm_container_registry.acr.id }
output "acr_login_server" { value = azurerm_container_registry.acr.login_server }
output "kv_id" { value = azurerm_key_vault.kv.id }
output "kv_name" { value = azurerm_key_vault.kv.name }
output "cosmos_account_name" { value = azurerm_cosmosdb_account.cosmos.name }
output "servicebus_id" { value = azurerm_servicebus_namespace.sb.id }
output "servicebus_fqdn" { value = "${azurerm_servicebus_namespace.sb.name}.servicebus.windows.net" }
output "cosmos_account_id" { value = azurerm_cosmosdb_account.cosmos.id }