data "azurerm_client_config" "current" {}

locals {
  flat = replace(var.suffix, "-", "") # shopkartdevcin
}

# ---------- ACR ----------
resource "azurerm_container_registry" "acr" {
  name                          = "cr${local.flat}01"
  resource_group_name           = var.resource_group_name
  location                      = var.location
  sku                           = "Premium"
  admin_enabled                 = false
  public_network_access_enabled = true # needed for ACR Tasks builds on our budget
  network_rule_bypass_option    = "AzureServices"
  tags                          = var.tags
}

resource "azurerm_private_endpoint" "acr" {
  name                = "pe-acr-${var.suffix}"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.pe_subnet_id
  tags                = var.tags

  private_service_connection {
    name                           = "psc-acr-${var.suffix}"
    private_connection_resource_id = azurerm_container_registry.acr.id
    subresource_names              = ["registry"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "default"
    private_dns_zone_ids = [var.acr_dns_zone_id]
  }
}

# ---------- Key Vault ----------
resource "azurerm_key_vault" "kv" {
  name                       = "kv-${var.suffix}01"
  location                   = var.location
  resource_group_name        = var.resource_group_name
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  sku_name                   = "standard"
  rbac_authorization_enabled = true
  purge_protection_enabled   = false # demo only; prod: true
  soft_delete_retention_days = 7
  tags                       = var.tags

  network_acls {
    default_action = "Deny"
    bypass         = "AzureServices"
    ip_rules       = var.allowed_ip_ranges
  }
}

resource "azurerm_role_assignment" "kv_admins" {
  for_each             = toset(var.kv_admin_object_ids)
  scope                = azurerm_key_vault.kv.id
  role_definition_name = "Key Vault Administrator"
  principal_id         = each.value
}

resource "azurerm_private_endpoint" "kv" {
  name                = "pe-kv-${var.suffix}"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.pe_subnet_id
  tags                = var.tags

  private_service_connection {
    name                           = "psc-kv-${var.suffix}"
    private_connection_resource_id = azurerm_key_vault.kv.id
    subresource_names              = ["vault"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "default"
    private_dns_zone_ids = [var.kv_dns_zone_id]
  }
}

# ---------- Cosmos DB (Mongo API, serverless) ----------
resource "azurerm_cosmosdb_account" "cosmos" {
  name                          = "cosmos-${var.suffix}01"
  location                      = var.location
  resource_group_name           = var.resource_group_name
  offer_type                    = "Standard"
  kind                          = "MongoDB"
  mongo_server_version          = "4.2"
  public_network_access_enabled = false
  tags                          = var.tags

  capabilities { name = "EnableMongo" }
  capabilities { name = "EnableServerless" }

  consistency_policy {
    consistency_level = "Session"
  }

  geo_location {
    location          = var.location
    failover_priority = 0
  }
}

resource "azurerm_cosmosdb_mongo_database" "orderdb" {
  name                = "orderdb"
  resource_group_name = var.resource_group_name
  account_name        = azurerm_cosmosdb_account.cosmos.name
}

resource "azurerm_private_endpoint" "cosmos" {
  name                = "pe-cosmos-${var.suffix}"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.pe_subnet_id
  tags                = var.tags

  private_service_connection {
    name                           = "psc-cosmos-${var.suffix}"
    private_connection_resource_id = azurerm_cosmosdb_account.cosmos.id
    subresource_names              = ["MongoDB"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "default"
    private_dns_zone_ids = [var.cosmos_dns_zone_id]
  }
}

resource "azurerm_key_vault_secret" "cosmos_conn" {
  name         = "cosmos-mongo-connection-string"
  value        = azurerm_cosmosdb_account.cosmos.primary_mongodb_connection_string
  key_vault_id = azurerm_key_vault.kv.id
  depends_on   = [azurerm_role_assignment.kv_admins]
}

# ---------- Service Bus (Standard) ----------
resource "azurerm_servicebus_namespace" "sb" {
  name                = "sb-${var.suffix}01"
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = "Standard"
  local_auth_enabled  = false
  minimum_tls_version = "1.2"
  tags                = var.tags
}

resource "azurerm_servicebus_queue" "orders" {
  name         = "orders"
  namespace_id = azurerm_servicebus_namespace.sb.id
}