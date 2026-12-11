resource "random_string" "suffix" {
  length  = 6
  upper   = false
  special = false
}

resource "random_password" "db" {
  length  = 24
  special = false
}

resource "random_password" "session_secret" {
  length  = 48
  special = false
}

resource "azurerm_postgresql_flexible_server" "main" {
  name                   = "psql-${local.name}-${random_string.suffix.result}"
  resource_group_name    = azurerm_resource_group.main.name
  location               = "centralus"
  version                = "16"
  sku_name               = "B_Standard_B1ms"
  storage_mb             = 32768
  backup_retention_days  = 7
  administrator_login    = "nestapiadmin"
  administrator_password = random_password.db.result

  public_network_access_enabled = true
  tags                          = local.tags

  lifecycle {
    ignore_changes = [zone]
  }
}

resource "azurerm_postgresql_flexible_server_database" "app" {
  name      = "devnodedb"
  server_id = azurerm_postgresql_flexible_server.main.id
  charset   = "UTF8"
  collation = "en_US.utf8"
}

# Lets Azure Hosted Services (the container app) reach the database
resource "azurerm_postgresql_flexible_server_firewall_rule" "azure_services" {
  name             = "AllowAzureServices"
  server_id        = azurerm_postgresql_flexible_server.main.id
  start_ip_address = "0.0.0.0"
  end_ip_address   = "0.0.0.0"
}

# Lets YOU run psql from your machine (a single /32 address)
resource "azurerm_postgresql_flexible_server_firewall_rule" "my_ip" {
  name             = "AllowMyIP"
  server_id        = azurerm_postgresql_flexible_server.main.id
  start_ip_address = cidrhost(var.allowed_ip_cidr, 0)
  end_ip_address   = cidrhost(var.allowed_ip_cidr, 0)
}