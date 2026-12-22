# Values the Kubernetes manifests need
output "tenant_id" { value = data.azurerm_client_config.root.tenant_id }
output "order_service_client_id" { value = azurerm_user_assigned_identity.order_service.client_id }
output "makeline_service_client_id" { value = azurerm_user_assigned_identity.makeline_service.client_id }
output "acr_login_server" { value = module.data_services.acr_login_server }
output "key_vault_name" { value = module.data_services.kv_name }
output "servicebus_fqdn" { value = module.data_services.servicebus_fqdn }
output "cosmos_account_name" { value = module.data_services.cosmos_account_name }
output "appgw_public_ip" { value = module.appgw.public_ip }