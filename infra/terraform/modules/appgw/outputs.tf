output "appgw_id" { value = azurerm_application_gateway.agw.id }
output "appgw_identity_id" { value = azurerm_user_assigned_identity.appgw.id }
output "public_ip" { value = azurerm_public_ip.appgw.ip_address }