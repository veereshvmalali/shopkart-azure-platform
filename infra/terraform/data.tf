# Read the portal-built hub (lookup only)
data "azurerm_virtual_network" "hub" {
  provider            = azurerm.hub
  name                = "vnet-hub-cin"
  resource_group_name = "rg-connectivity-hub-cin"
}

# Zones linked to the spoke. AKS zone left out: AKS links it itself.
locals {
  spoke_dns_zones = [
    "privatelink.azurecr.io",
    "privatelink.vaultcore.azure.net",
    "privatelink.mongo.cosmos.azure.com",
  ]
}

# Look up the 3 hub DNS zones (private endpoints register their records here)
data "azurerm_private_dns_zone" "zones" {
  provider            = azurerm.hub
  for_each            = toset(local.spoke_dns_zones)
  name                = each.value
  resource_group_name = "rg-connectivity-dns-cin"
}

# AKS private DNS zone (hub)
data "azurerm_private_dns_zone" "aks" {
  provider            = azurerm.hub
  name                = "privatelink.centralindia.azmk8s.io"
  resource_group_name = "rg-connectivity-dns-cin"
}

# Central Log Analytics workspace (management subscription)
data "azurerm_log_analytics_workspace" "central" {
  provider            = azurerm.management
  name                = "log-shopkart-cin"
  resource_group_name = "rg-management-logs-cin"
}

data "azurerm_client_config" "root" {}