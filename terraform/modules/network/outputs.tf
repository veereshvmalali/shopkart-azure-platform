output "vnet_id" { value = azurerm_virtual_network.spoke.id }
output "vnet_name" { value = azurerm_virtual_network.spoke.name }
output "subnet_ids" { value = local.subnet_ids }
output "route_table_id" { value = azurerm_route_table.spoke.id }