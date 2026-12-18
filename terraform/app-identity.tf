# One managed identity per service that needs Azure access.
# Namespace + service account names must match the Kubernetes manifests exactly.
locals {
  app_namespace = "shopkart"
}

# ---------- order-service: sends orders to Service Bus ----------
resource "azurerm_user_assigned_identity" "order_service" {
  name                = "id-order-service-${local.suffix}"
  location            = var.location
  resource_group_name = azurerm_resource_group.main.name
  tags                = local.tags
}

resource "azurerm_federated_identity_credential" "order_service" {
  name                = "fic-order-service"
  resource_group_name = azurerm_resource_group.main.name
  parent_id           = azurerm_user_assigned_identity.order_service.id
  audience            = ["api://AzureADTokenExchange"]
  issuer              = module.aks.oidc_issuer_url
  subject             = "system:serviceaccount:${local.app_namespace}:order-service"
}

resource "azurerm_role_assignment" "order_service_sb" {
  scope                = module.data_services.servicebus_id
  role_definition_name = "Azure Service Bus Data Sender"
  principal_id         = azurerm_user_assigned_identity.order_service.principal_id
}

# ---------- makeline-service: reads orders + reads the Cosmos secret ----------
resource "azurerm_user_assigned_identity" "makeline_service" {
  name                = "id-makeline-service-${local.suffix}"
  location            = var.location
  resource_group_name = azurerm_resource_group.main.name
  tags                = local.tags
}

resource "azurerm_federated_identity_credential" "makeline_service" {
  name                = "fic-makeline-service"
  resource_group_name = azurerm_resource_group.main.name
  parent_id           = azurerm_user_assigned_identity.makeline_service.id
  audience            = ["api://AzureADTokenExchange"]
  issuer              = module.aks.oidc_issuer_url
  subject             = "system:serviceaccount:${local.app_namespace}:makeline-service"
}

resource "azurerm_role_assignment" "makeline_service_sb" {
  scope                = module.data_services.servicebus_id
  role_definition_name = "Azure Service Bus Data Receiver"
  principal_id         = azurerm_user_assigned_identity.makeline_service.principal_id
}

resource "azurerm_role_assignment" "makeline_service_kv" {
  scope                = module.data_services.kv_id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_user_assigned_identity.makeline_service.principal_id
}

# makeline lists the Cosmos connection string via the Azure API using its identity
resource "azurerm_role_assignment" "makeline_service_cosmos" {
  scope                = module.data_services.cosmos_account_id
  role_definition_name = "DocumentDB Account Contributor"
  principal_id         = azurerm_user_assigned_identity.makeline_service.principal_id
}