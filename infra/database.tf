resource "random_string" "suffix" {
    length = 6
    upper = false
    special = false
}

resource "random_password" "db" {
    length = 24
    special = false
}

resource "random_password" "session_secret" {
    length = 48
    special = false
}

resource "azurerm_postgresql_flexible_server" "main" {
    name = "psql-${local.name}-${random_string.suffix.result}"
    resource_group_name = azurerm_resource_group.main.name
    location = azurerm_resource_group.main.location
    version = "16"
    sku_name = "B_Standard_b1ms"
    storage_mb = 32768
    backup_retention_days = 7
    administrator_login = "nestapiadmin"
    administrator_password = random_password.db.result

    public_network_access_enabled = true
    tags = local.tags

    lifecycle {
        ignore_changes = [zone]
    }
}

resource "azurerm_postgresql_flexible_server_database" "app" {
    name = "devnodedb"
    server_id = azurerm_postgresql_flexible_server.main.id
    charset = "UTF8"
    collation = "en_US.utf8"
}

# Lets Azure Hosted Services (the container app) reach the database