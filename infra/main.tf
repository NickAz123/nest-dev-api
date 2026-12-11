/*
Locals = local variables that can be used in this files

The main is what is usually read to spin up resources by Terraform. Resources are declared and created below. A few notes about conventions...

If a resource relies on another resource, it will reference the resource it relies on first, for example, azurerm_resource_group.main.location, instead of the local variables. This ensures terraform creates the independent group first, and azure can allocate the childred.
*/

locals {
  name = "${var.prefix}-prod"
  tags = {
    project    = "nest-dev-api"
    env        = "prod"
    managed_by = "terraform"
  }
}

resource "azurerm_resource_group" "main" {
  name     = "rg-${local.name}"
  location = var.location
  tags     = local.tags
}

resource "azurerm_log_analytics_workspace" "main" {
  name                = "log-${local.name}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  sku                 = "PerGB2018"
  retention_in_days   = 30
  tags                = local.tags
}

resource "azurerm_container_app_environment" "main" {
  name                       = "cae-${local.name}"
  location                   = azurerm_resource_group.main.location
  resource_group_name        = azurerm_resource_group.main.name
  log_analytics_workspace_id = azurerm_log_analytics_workspace.main.id
  tags                       = local.tags
}