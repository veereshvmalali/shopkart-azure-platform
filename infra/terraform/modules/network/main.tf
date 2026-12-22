resource "azurerm_virtual_network" "spoke" {
  name                = "vnet-${var.suffix}"
  location            = var.location
  resource_group_name = var.resource_group_name
  address_space       = [var.address_space]
  tags                = var.tags
}

locals {
  ranges = {
    aks    = cidrsubnet(var.address_space, 6, 0)
    pe     = cidrsubnet(var.address_space, 8, 4)
    appgw  = cidrsubnet(var.address_space, 8, 5)
    devops = cidrsubnet(var.address_space, 8, 6)
    jump   = cidrsubnet(var.address_space, 8, 7)
  }
}

resource "azurerm_subnet" "aks" {
  name                 = "snet-aks-${var.suffix}"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.spoke.name
  address_prefixes     = [local.ranges.aks]
}

resource "azurerm_subnet" "pe" {
  name                 = "snet-pe-${var.suffix}"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.spoke.name
  address_prefixes     = [local.ranges.pe]
}

resource "azurerm_subnet" "appgw" {
  name                 = "snet-appgw-${var.suffix}"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.spoke.name
  address_prefixes     = [local.ranges.appgw]
}

resource "azurerm_subnet" "devops" {
  name                 = "snet-devops-${var.suffix}"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.spoke.name
  address_prefixes     = [local.ranges.devops]

  delegation {
    name = "devops-pool"
    service_delegation {
      name    = "Microsoft.DevOpsInfrastructure/pools"
      actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
    }
  }
}

resource "azurerm_subnet" "jump" {
  name                 = "snet-jump-${var.suffix}"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.spoke.name
  address_prefixes     = [local.ranges.jump]
}

locals {
  subnet_ids = {
    aks    = azurerm_subnet.aks.id
    pe     = azurerm_subnet.pe.id
    appgw  = azurerm_subnet.appgw.id
    devops = azurerm_subnet.devops.id
    jump   = azurerm_subnet.jump.id
  }
}

resource "azurerm_network_security_group" "nsg" {
  for_each            = local.subnet_ids
  name                = "nsg-${each.key}-${var.suffix}"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

resource "azurerm_subnet_network_security_group_association" "nsg" {
  for_each                  = local.subnet_ids
  subnet_id                 = each.value
  network_security_group_id = azurerm_network_security_group.nsg[each.key].id
}

resource "azurerm_network_security_rule" "appgw_gateway_manager" {
  name                        = "allow-gateway-manager"
  priority                    = 100
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_address_prefix       = "GatewayManager"
  source_port_range           = "*"
  destination_address_prefix  = "*"
  destination_port_range      = "65200-65535"
  resource_group_name         = var.resource_group_name
  network_security_group_name = azurerm_network_security_group.nsg["appgw"].name
}

resource "azurerm_network_security_rule" "appgw_web" {
  name                        = "allow-web-inbound"
  priority                    = 110
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_address_prefix       = "Internet"
  source_port_range           = "*"
  destination_address_prefix  = "*"
  destination_port_ranges     = ["80", "443"]
  resource_group_name         = var.resource_group_name
  network_security_group_name = azurerm_network_security_group.nsg["appgw"].name
}

resource "azurerm_route_table" "spoke" {
  name                          = "rt-${var.suffix}"
  location                      = var.location
  resource_group_name           = var.resource_group_name
  bgp_route_propagation_enabled = false
  tags                          = var.tags

  route {
    name                   = "default-to-firewall"
    address_prefix         = "0.0.0.0/0"
    next_hop_type          = "VirtualAppliance"
    next_hop_in_ip_address = var.firewall_private_ip
  }
}

resource "azurerm_subnet_route_table_association" "aks" {
  subnet_id      = azurerm_subnet.aks.id
  route_table_id = azurerm_route_table.spoke.id
}

resource "azurerm_subnet_route_table_association" "devops" {
  subnet_id      = azurerm_subnet.devops.id
  route_table_id = azurerm_route_table.spoke.id
}

resource "azurerm_subnet_route_table_association" "jump" {
  subnet_id      = azurerm_subnet.jump.id
  route_table_id = azurerm_route_table.spoke.id
}

resource "azurerm_virtual_network_peering" "spoke_to_hub" {
  name                         = "peer-${var.suffix}-to-hub"
  resource_group_name          = var.resource_group_name
  virtual_network_name         = azurerm_virtual_network.spoke.name
  remote_virtual_network_id    = var.hub_vnet_id
  allow_virtual_network_access = true
  allow_forwarded_traffic      = true
}

resource "azurerm_virtual_network_peering" "hub_to_spoke" {
  provider                     = azurerm.hub
  name                         = "peer-hub-to-${var.suffix}"
  resource_group_name          = var.hub_resource_group_name
  virtual_network_name         = var.hub_vnet_name
  remote_virtual_network_id    = azurerm_virtual_network.spoke.id
  allow_virtual_network_access = true
  allow_forwarded_traffic      = true
}

resource "azurerm_private_dns_zone_virtual_network_link" "spoke" {
  provider              = azurerm.hub
  for_each              = toset(var.dns_zone_names)
  name                  = "link-vnet-${var.suffix}"
  resource_group_name   = var.dns_zone_resource_group_name
  private_dns_zone_name = each.value
  virtual_network_id    = azurerm_virtual_network.spoke.id
  registration_enabled  = false
  tags                  = var.tags
}