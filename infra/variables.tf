/*
    A variable with a default is optional. One without (like image_tag) must be supplied. sensitive = true hides the value in plan output and logs. The value still ends up in state, which is why the state account blocks public access. Values come from TF_VAR_<name> environment variables, -var flags or .tfvars files.
*/

variable "location" {
  type    = string
  default = "westus3"
}

variable "prefix" {
  description = "Short name used in resource names"
  type        = string
  default     = "nestapi"
}

variable "image_tag" {
  description = "Tag of the API image in GHCR (the git SHA)"
  type        = string
}

variable "ghcr_username" {
  description = "GitHub username that owns the read:packages token"
  type        = string
}

variable "ghcr_pull_token" {
  description = "GitHub PAT with read:packages"
  type        = string
  sensitive   = true
}

variable "allowed_ip_cidr" {
  description = "Your public IP in CIDR form, e.g. 203.0.113.7/32"
  type        = string
  sensitive   = true
}

variable "budget_email" {
  description = "Where budget alerts are sent"
  type        = string
  sensitive   = true
}
