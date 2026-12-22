terraform {
  backend "azurerm" {
    tenant_id            = "9263e7bd-aca3-4156-8706-a9b083dbd8c5"
    subscription_id      = "b0f889c1-4ed3-40ec-9f75-0f4c79eaadf2"
    resource_group_name  = "rg-management-tfstate-cin"
    storage_account_name = "stshopkarttfstatecin01"
    container_name       = "tfstate"
    use_azuread_auth     = true
  }
}