# Terraform; provider versions; state backend

terraform {
    required_version: ">= 1.9"

    /*
    providers are plugins for different platforms
    /*

    required_providers {
        azurerm = {
            source = "hashicorp/azurerm"
            version = "~>4.0"
        }
        random = {
            source = "hashicorp/random"
            version = "~>3.6"
        }
    }

    /*
    resources are managed items with the first word being the type, the second is the nickname. Backend below for example, is where your state belongs. Azure Auth = true uses azure login, so no secrets are stored.
    */

    backend "azurerm" {
        resource_group_name = "rg-tfstate"
        storage_account_name = "sttfstate1232313312"
        container_name = "tfstate"
        key = "nest-dev-api.tfstate"
        use_azuread_auth = true
    }


}