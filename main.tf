locals {
  suffix = var.initials
  tags   = merge(var.tags, { owner = var.initials })
}

resource "azurerm_resource_group" "lab" {
  name     = "rg-sqlvm-tf-${local.suffix}"
  location = var.location
  tags     = local.tags
}

resource "azurerm_virtual_network" "lab" {
  name                = "vnet-sqlvm-tf-${local.suffix}"
  location            = azurerm_resource_group.lab.location
  resource_group_name = azurerm_resource_group.lab.name
  address_space       = ["10.20.0.0/16"]
  tags                = local.tags
}

resource "azurerm_subnet" "sql" {
  name                            = "snet-sql"
  resource_group_name             = azurerm_resource_group.lab.name
  virtual_network_name            = azurerm_virtual_network.lab.name
  address_prefixes                = ["10.20.1.0/24"]
  default_outbound_access_enabled = false
}

resource "azurerm_network_security_group" "sql" {
  name                = "nsg-sqlvm-tf-${local.suffix}"
  location            = azurerm_resource_group.lab.location
  resource_group_name = azurerm_resource_group.lab.name
  tags                = local.tags
}

resource "azurerm_subnet_network_security_group_association" "sql" {
  subnet_id                 = azurerm_subnet.sql.id
  network_security_group_id = azurerm_network_security_group.sql.id
}

resource "azurerm_network_interface" "vm" {
  name                           = "nic-sqlvm-tf-${local.suffix}"
  location                       = azurerm_resource_group.lab.location
  resource_group_name            = azurerm_resource_group.lab.name
  accelerated_networking_enabled = true
  tags                           = local.tags

  ip_configuration {
    name                          = "ipconfig1"
    subnet_id                     = azurerm_subnet.sql.id
    private_ip_address_allocation = "Dynamic"
  }
}

resource "azurerm_windows_virtual_machine" "sql" {
  name                  = "vm-sqltf-${local.suffix}"
  computer_name         = "sqltf${local.suffix}"
  resource_group_name   = azurerm_resource_group.lab.name
  location              = azurerm_resource_group.lab.location
  size                  = var.vm_size
  admin_username        = var.admin_username
  admin_password        = var.admin_password
  network_interface_ids = [azurerm_network_interface.vm.id]
  secure_boot_enabled   = true
  vtpm_enabled          = true
  tags                  = local.tags

  os_disk {
    name                 = "disk-sqltf-${local.suffix}-os"
    caching              = "ReadWrite"
    storage_account_type = "Premium_LRS"
  }

  source_image_reference {
    publisher = "MicrosoftSQLServer"
    offer     = "sql2022-ws2022"
    sku       = "sqldev-gen2"
    version   = "latest"
  }

  boot_diagnostics {}

  depends_on = [
    azurerm_subnet_nat_gateway_association.sql,
    azurerm_subnet_network_security_group_association.sql,
  ]
}

resource "azurerm_managed_disk" "data" {
  name                 = "disk-sqltf-${local.suffix}-data"
  location             = azurerm_resource_group.lab.location
  resource_group_name  = azurerm_resource_group.lab.name
  storage_account_type = "Premium_LRS"
  create_option        = "Empty"
  disk_size_gb         = var.data_disk_size_gb
  tags                 = local.tags
}

resource "azurerm_managed_disk" "log" {
  name                 = "disk-sqltf-${local.suffix}-log"
  location             = azurerm_resource_group.lab.location
  resource_group_name  = azurerm_resource_group.lab.name
  storage_account_type = "Premium_LRS"
  create_option        = "Empty"
  disk_size_gb         = var.log_disk_size_gb
  tags                 = local.tags
}

resource "azurerm_virtual_machine_data_disk_attachment" "data" {
  managed_disk_id    = azurerm_managed_disk.data.id
  virtual_machine_id = azurerm_windows_virtual_machine.sql.id
  lun                = 0
  caching            = "ReadOnly"
}

resource "azurerm_virtual_machine_data_disk_attachment" "log" {
  managed_disk_id    = azurerm_managed_disk.log.id
  virtual_machine_id = azurerm_windows_virtual_machine.sql.id
  lun                = 1
  caching            = "None"
}

resource "azurerm_mssql_virtual_machine" "sql" {
  virtual_machine_id               = azurerm_windows_virtual_machine.sql.id
  sql_license_type                 = "PAYG"
  sql_connectivity_type            = "PRIVATE"
  sql_connectivity_port            = 1433
  sql_connectivity_update_username = var.sql_login
  sql_connectivity_update_password = var.sql_password
  tags                             = local.tags

  auto_patching {
    day_of_week                            = var.patch_day
    maintenance_window_starting_hour       = var.patch_start_hour
    maintenance_window_duration_in_minutes = var.patch_window_minutes
  }

  storage_configuration {
    disk_type             = "NEW"
    storage_workload_type = "OLTP"

    data_settings {
      default_file_path = "F:\\SQLData"
      luns              = [0]
    }

    log_settings {
      default_file_path = "G:\\SQLLog"
      luns              = [1]
    }

    temp_db_settings {
      default_file_path = "D:\\TempDb"
      luns              = []
    }
  }

  depends_on = [
    azurerm_virtual_machine_data_disk_attachment.data,
    azurerm_virtual_machine_data_disk_attachment.log,
  ]
}
