variable "subscription_id" {
  description = "Azure subscription ID to deploy into."
  type        = string
  default     = ""
}

variable "location" {
  description = "Azure region for all resources."
  type        = string
  default     = "eastus"
}

variable "initials" {
  description = "Your initials, 2-4 lowercase letters."
  type        = string

  validation {
    condition     = can(regex("^[a-z]{2,4}$", var.initials))
    error_message = "Use 2-4 lowercase letters, for example jd."
  }
}

variable "vm_size" {
  description = "VM size. Keep a size with a local temp disk."
  type        = string
  default     = "Standard_E4bds_v5"
}

variable "admin_username" {
  description = "Local Windows administrator name."
  type        = string
  default     = "azureadmin"
}

variable "admin_password" {
  description = "Local administrator password (TF_VAR_)."
  type        = string
  sensitive   = true
}

variable "sql_login" {
  description = "SQL authentication sysadmin login."
  type        = string
  default     = "sqladmin"
}

variable "sql_password" {
  description = "Password for the SQL login (TF_VAR_)."
  type        = string
  sensitive   = true
}

variable "enable_bastion" {
  description = "Deploy a paid dedicated Basic Bastion host (enabled by default). Disable only when using an alternative such as Bastion Developer."
  type        = bool
  default     = true
}

variable "data_disk_size_gb" {
  description = "Size of the SQL data disk in GiB."
  type        = number
  default     = 128
}

variable "log_disk_size_gb" {
  description = "Size of the SQL log disk in GiB."
  type        = number
  default     = 64
}

variable "patch_day" {
  description = "Automated patching day of week."
  type        = string
  default     = "Sunday"
}

variable "patch_start_hour" {
  description = "Patching window start hour (VM local time)."
  type        = number
  default     = 2
}

variable "patch_window_minutes" {
  description = "Patching window length in minutes."
  type        = number
  default     = 60
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default = {
    workshop    = "adp-sqlvm-lab"
    environment = "lab"
  }
}