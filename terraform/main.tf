resource "azurerm_resource_group" "main" {
  name     = "rg-${local.suffix}"
  location = var.location
  tags     = local.tags
}

module "network" {
  source = "./modules/network"

  providers = {
    azurerm     = azurerm
    azurerm.hub = azurerm.hub
  }

  suffix                       = local.suffix
  location                     = var.location
  resource_group_name          = azurerm_resource_group.main.name
  address_space                = var.spoke_address_space
  firewall_private_ip          = var.firewall_private_ip
  hub_vnet_id                  = data.azurerm_virtual_network.hub.id
  hub_vnet_name                = data.azurerm_virtual_network.hub.name
  hub_resource_group_name      = data.azurerm_virtual_network.hub.resource_group_name
  dns_zone_names               = local.spoke_dns_zones
  dns_zone_resource_group_name = "rg-connectivity-dns-cin"
  tags                         = local.tags
}

module "data_services" {
  source = "./modules/data-services"

  suffix              = local.suffix
  location            = var.location
  resource_group_name = azurerm_resource_group.main.name
  pe_subnet_id        = module.network.subnet_ids["pe"]
  acr_dns_zone_id     = data.azurerm_private_dns_zone.zones["privatelink.azurecr.io"].id
  kv_dns_zone_id      = data.azurerm_private_dns_zone.zones["privatelink.vaultcore.azure.net"].id
  cosmos_dns_zone_id  = data.azurerm_private_dns_zone.zones["privatelink.mongo.cosmos.azure.com"].id
  allowed_ip_ranges   = var.allowed_ip_ranges
  kv_admin_object_ids = var.kv_admin_object_ids
  tags                = local.tags
}

module "aks" {
  source = "./modules/aks"

  suffix                     = local.suffix
  location                   = var.location
  resource_group_name        = azurerm_resource_group.main.name
  vnet_id                    = module.network.vnet_id
  aks_subnet_id              = module.network.subnet_ids["aks"]
  route_table_id             = module.network.route_table_id
  aks_dns_zone_id            = data.azurerm_private_dns_zone.aks.id
  acr_id                     = module.data_services.acr_id
  log_analytics_workspace_id = data.azurerm_log_analytics_workspace.central.id
  cluster_admin_object_ids   = var.cluster_admin_object_ids
  cluster_writer_object_ids  = var.cluster_writer_object_ids
  tags                       = local.tags
  appgw_id                   = module.appgw.appgw_id
}

module "appgw" {
  source = "./modules/appgw"

  suffix              = local.suffix
  location            = var.location
  resource_group_name = azurerm_resource_group.main.name
  appgw_subnet_id     = module.network.subnet_ids["appgw"]
  key_vault_id        = module.data_services.kv_id
  tags                = local.tags
}