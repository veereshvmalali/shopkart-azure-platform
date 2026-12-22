data "azurerm_client_config" "current" {}

# ---------- Control-plane identity (created first, so its roles exist before the cluster) ----------
resource "azurerm_user_assigned_identity" "aks" {
  name                = "id-aks-${var.suffix}"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

# AKS must write its API-server DNS record into the hub zone
resource "azurerm_role_assignment" "aks_dns" {
  scope                = var.aks_dns_zone_id
  role_definition_name = "Private DNS Zone Contributor"
  principal_id         = azurerm_user_assigned_identity.aks.principal_id
}

# AKS must join nodes to our subnet and read our route table
resource "azurerm_role_assignment" "aks_vnet" {
  scope                = var.vnet_id
  role_definition_name = "Network Contributor"
  principal_id         = azurerm_user_assigned_identity.aks.principal_id
}

resource "azurerm_role_assignment" "aks_rt" {
  scope                = var.route_table_id
  role_definition_name = "Network Contributor"
  principal_id         = azurerm_user_assigned_identity.aks.principal_id
}

# ---------- The cluster ----------
resource "azurerm_kubernetes_cluster" "aks" {
  name                = "aks-${var.suffix}"
  location            = var.location
  resource_group_name = var.resource_group_name
  sku_tier            = "Free" # demo; prod would use Standard (uptime SLA)
  tags                = var.tags

  # Private cluster: API server gets a private IP only, registered in the hub DNS zone
  private_cluster_enabled             = true
  private_dns_zone_id                 = var.aks_dns_zone_id
  dns_prefix_private_cluster          = "aks-${var.suffix}"
  private_cluster_public_fqdn_enabled = false

  # Security: Entra login + Azure RBAC, no local admin account
  local_account_disabled            = true
  role_based_access_control_enabled = true
  azure_active_directory_role_based_access_control {
    azure_rbac_enabled = true
    tenant_id          = data.azurerm_client_config.current.tenant_id
  }

  # Workload identity: pods get Entra identities (no secrets)
  oidc_issuer_enabled       = true
  workload_identity_enabled = true

  # Patching
  automatic_upgrade_channel = "patch"
  node_os_upgrade_channel   = "NodeImage"

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.aks.id]
  }

  default_node_pool {
    name                         = "system"
    vm_size                      = var.node_vm_size
    node_count                   = 2
    zones                        = ["1", "2", "3"]
    vnet_subnet_id               = var.aks_subnet_id
    os_disk_type                 = "Ephemeral" # OS on the VM's local disk: faster, no disk cost
    os_disk_size_gb              = 64
    only_critical_addons_enabled = true # keep app pods off the system nodes
    temporary_name_for_rotation  = "systemtmp"
    tags                         = var.tags

    upgrade_settings {
      max_surge = "10%"
    }
  }

  network_profile {
    network_plugin      = "azure"
    network_plugin_mode = "overlay" # pods get IPs from a private overlay, saves VNet IPs
    network_data_plane  = "cilium"
    network_policy      = "cilium"
    outbound_type       = "userDefinedRouting" # egress via our route table -> hub firewall
    pod_cidr            = "192.168.0.0/16"
    service_cidr        = "172.16.0.0/16"
    dns_service_ip      = "172.16.0.10"
    load_balancer_sku   = "standard"
  }

  # Add-ons
  azure_policy_enabled = true
  key_vault_secrets_provider {
    secret_rotation_enabled = true
  }
  oms_agent {
    log_analytics_workspace_id      = var.log_analytics_workspace_id
    msi_auth_for_monitoring_enabled = true
  }

  ingress_application_gateway {
    gateway_id = var.appgw_id
  }

  depends_on = [
    azurerm_role_assignment.aks_dns,
    azurerm_role_assignment.aks_vnet,
    azurerm_role_assignment.aks_rt,
  ]
}

# ---------- User pool: app pods run here, autoscaled 1-4 ----------
resource "azurerm_kubernetes_cluster_node_pool" "user" {
  name                  = "user"
  kubernetes_cluster_id = azurerm_kubernetes_cluster.aks.id
  mode                  = "User"
  vm_size               = var.node_vm_size
  auto_scaling_enabled  = true
  min_count             = 1
  max_count             = 4
  zones                 = ["1", "2", "3"]
  vnet_subnet_id        = var.aks_subnet_id
  os_disk_type          = "Ephemeral"
  os_disk_size_gb       = 64
  tags                  = var.tags

  upgrade_settings {
    max_surge = "10%"
  }

  lifecycle {
    ignore_changes = [node_count] # the autoscaler changes this, don't fight it
  }
}

# ---------- Access ----------
# Nodes pull images from ACR (kubelet identity is created by AKS)
resource "azurerm_role_assignment" "acr_pull" {
  scope                = var.acr_id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_kubernetes_cluster.aks.kubelet_identity[0].object_id
}

resource "azurerm_role_assignment" "cluster_admins" {
  for_each             = toset(var.cluster_admin_object_ids)
  scope                = azurerm_kubernetes_cluster.aks.id
  role_definition_name = "Azure Kubernetes Service RBAC Cluster Admin"
  principal_id         = each.value
}

resource "azurerm_role_assignment" "cluster_writers" {
  for_each             = toset(var.cluster_writer_object_ids)
  scope                = azurerm_kubernetes_cluster.aks.id
  role_definition_name = "Azure Kubernetes Service RBAC Writer"
  principal_id         = each.value
}