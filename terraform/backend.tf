terraform {
  backend "azurerm" {
    resource_group_name  = "tfstate-rg"
    storage_account_name = "kamithtfstate2026"
    container_name       = "tfstate"
    key                  = "watch-boutique.tfstate"
  }
}
