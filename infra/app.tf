resource "azurerm_container_app" "api" {
  name                         = "nestapi"
  resource_group_name          = azurerm_resource_group.main.name
  container_app_environment_id = azurerm_container_app_environment.main.id
  revision_mode                = "Single"
  tags                         = local.tags

  registry {
    server               = "ghcr.io"
    username             = var.ghcr_username
    password_secret_name = "ghcr-token"
  }

  secret {
    name  = "ghcr-token"
    value = var.ghcr_pull_token
  }
  secret {
    name  = "db-password"
    value = random_password.db.result
  }
  secret {
    name  = "session-secret"
    value = random_password.session_secret.result
  }

  template {
    min_replicas = 0
    max_replicas = 1

    http_scale_rule {
      name                = "http"
      concurrent_requests = "50"
    }

    container {
      name   = "api"
      image  = "ghcr.io/nickaz123/nest-dev-api:${var.image_tag}"
      cpu    = 0.25
      memory = "0.5Gi"

      env {
        name  = "NODE_ENV"
        value = "production"
      }
      env {
        name  = "PORT"
        value = "9000"
      }
      env {
        name  = "DB_HOST"
        value = azurerm_postgresql_flexible_server.main.fqdn
      }
      env {
        name  = "DB_PORT"
        value = "5432"
      }
      env {
        name  = "DB_NAME"
        value = azurerm_postgresql_flexible_server_database.app.name
      }
      env {
        name  = "DB_USER"
        value = azurerm_postgresql_flexible_server.main.administrator_login
      }
      env {
        name        = "DB_PASSWORD"
        secret_name = "db-password"
      }
      env {
        name  = "DB_SSL"
        value = "true"
      }
      env {
        name  = "REDIS_URL"
        value = "redis://localhost:6379"
      }
      env {
        name        = "SECRET_KEY"
        secret_name = "session-secret"
      }
      env {
        name  = "SESSION_COOKIE_SECURE"
        value = "true"
      }

      liveness_probe {
        transport = "HTTP"
        port      = 9000
        path      = "/health"
      }
      readiness_probe {
        transport = "HTTP"
        port      = 9000
        path      = "/health"
      }
    }

    container {
      name   = "redis"
      image  = "redis:7-alpine"
      cpu    = 0.25
      memory = "0.5Gi"
      args   = ["--save", "", "--appendonly", "no"]
    }
  }

  ingress {
    external_enabled           = true
    target_port                = 9000
    transport                  = "auto"
    allow_insecure_connections = false

    ip_security_restriction {
      name             = "me"
      action           = "Allow"
      ip_address_range = var.allowed_ip_cidr
      description      = "Only the owner"
    }

    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }
}

