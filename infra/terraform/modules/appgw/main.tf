# ---------- Public IP: the only public entry point ----------
resource "azurerm_public_ip" "appgw" {
  name                = "pip-appgw-${var.suffix}"
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = ["1", "2", "3"]
  tags                = var.tags
}

# ---------- WAF policy: blocks common web attacks (SQL injection, XSS...) ----------
resource "azurerm_web_application_firewall_policy" "waf" {
  name                = "waf-${var.suffix}"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags

  policy_settings {
    enabled            = true
    mode               = "Prevention" # block attacks, not just log them
    request_body_check = true
  }

  managed_rules {
    managed_rule_set {
      type    = "Microsoft_DefaultRuleSet"
      version = "2.1"
    }
  }
}

# ---------- Identity so App Gateway can read the TLS cert from Key Vault ----------
resource "azurerm_user_assigned_identity" "appgw" {
  name                = "id-appgw-${var.suffix}"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

resource "azurerm_role_assignment" "appgw_kv" {
  scope                = var.key_vault_id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_user_assigned_identity.appgw.principal_id
}

# ---------- Self-signed TLS certificate, created inside Key Vault ----------
resource "azurerm_key_vault_certificate" "tls" {
  name         = "shopkart-tls"
  key_vault_id = var.key_vault_id

  certificate_policy {
    issuer_parameters {
      name = "Self"
    }
    key_properties {
      exportable = true
      key_size   = 2048
      key_type   = "RSA"
      reuse_key  = true
    }
    secret_properties {
      content_type = "application/x-pkcs12"
    }
    x509_certificate_properties {
      subject            = "CN=${var.suffix}"
      validity_in_months = 12
      key_usage          = ["digitalSignature", "keyEncipherment"]
      extended_key_usage = ["1.3.6.1.5.5.7.3.1"] # server authentication
    }
  }
}

# ---------- Application Gateway (WAF_v2) ----------
resource "azurerm_application_gateway" "agw" {
  name                = "agw-${var.suffix}"
  location            = var.location
  resource_group_name = var.resource_group_name
  firewall_policy_id  = azurerm_web_application_firewall_policy.waf.id
  zones               = ["1", "2", "3"]
  tags                = var.tags

  sku {
    name = "WAF_v2"
    tier = "WAF_v2"
  }

  autoscale_configuration {
    min_capacity = 0 # scales to near-zero instances when idle (fixed hourly cost still applies)
    max_capacity = 2
  }

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.appgw.id]
  }

  gateway_ip_configuration {
    name      = "gwip"
    subnet_id = var.appgw_subnet_id
  }

  frontend_ip_configuration {
    name                 = "fe-public"
    public_ip_address_id = azurerm_public_ip.appgw.id
  }

  frontend_port {
    name = "port-80"
    port = 80
  }

  frontend_port {
    name = "port-443"
    port = 443
  }

  # The cert AGIC will attach to the HTTPS listener (referenced by name in the Ingress)
  ssl_certificate {
    name                = "shopkart-tls"
    key_vault_secret_id = azurerm_key_vault_certificate.tls.versionless_secret_id
  }

  # Placeholders - App Gateway can't be created empty. AGIC replaces these.
  backend_address_pool {
    name = "placeholder-pool"
  }

  backend_http_settings {
    name                  = "placeholder-settings"
    cookie_based_affinity = "Disabled"
    port                  = 80
    protocol              = "Http"
    request_timeout       = 30
  }

  http_listener {
    name                           = "placeholder-listener"
    frontend_ip_configuration_name = "fe-public"
    frontend_port_name             = "port-80"
    protocol                       = "Http"
  }

  request_routing_rule {
    name                       = "placeholder-rule"
    rule_type                  = "Basic"
    priority                   = 100
    http_listener_name         = "placeholder-listener"
    backend_address_pool_name  = "placeholder-pool"
    backend_http_settings_name = "placeholder-settings"
  }

  # AGIC owns routing config from now on - Terraform must not undo its changes
  lifecycle {
    ignore_changes = [
      backend_address_pool,
      backend_http_settings,
      http_listener,
      request_routing_rule,
      probe,
      frontend_port,
      redirect_configuration,
      url_path_map,
      ssl_certificate,
      tags,
    ]
  }

  depends_on = [azurerm_role_assignment.appgw_kv]
}