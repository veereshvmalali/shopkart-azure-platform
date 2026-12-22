# Default provider = the app subscription (dev or prod)
provider "azurerm" {
  features {}
  subscription_id                 = var.subscription_id
  resource_provider_registrations = "none"
}

# Hub subscription - to read the hub VNet, firewall and DNS zones, and create peering
provider "azurerm" {
  alias = "hub"
  features {}
  subscription_id                 = var.hub_subscription_id
  resource_provider_registrations = "none"
}

# Management subscription - to read the central Log Analytics workspace
provider "azurerm" {
  alias = "management"
  features {}
  subscription_id                 = var.management_subscription_id
  resource_provider_registrations = "none"
}