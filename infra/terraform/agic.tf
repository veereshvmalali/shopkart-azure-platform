# Permissions the AGIC add-on needs to manage App Gateway
resource "azurerm_role_assignment" "agic_appgw" {
  scope                = module.appgw.appgw_id
  role_definition_name = "Contributor"
  principal_id         = module.aks.agic_object_id
}

resource "azurerm_role_assignment" "agic_rg" {
  scope                = azurerm_resource_group.main.id
  role_definition_name = "Reader"
  principal_id         = module.aks.agic_object_id
}

resource "azurerm_role_assignment" "agic_subnet" {
  scope                = module.network.subnet_ids["appgw"]
  role_definition_name = "Network Contributor"
  principal_id         = module.aks.agic_object_id
}

# App Gateway uses a managed identity for Key Vault; AGIC must be allowed to "use" it
resource "azurerm_role_assignment" "agic_identity" {
  scope                = module.appgw.appgw_identity_id
  role_definition_name = "Managed Identity Operator"
  principal_id         = module.aks.agic_object_id
}