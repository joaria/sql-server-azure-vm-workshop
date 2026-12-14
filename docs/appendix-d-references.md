# Appendix D - Official references

[Workshop home](../README.md)

Use the current documentation for region/SKU availability, supported scenarios,
permissions, prices, and lifecycle notices. References reviewed December 2026.

## SQL VMs and operations

- [Create a SQL VM in the portal](https://learn.microsoft.com/azure/azure-sql/virtual-machines/windows/create-sql-vm-portal)
- [SQL VM performance checklist](https://learn.microsoft.com/azure/azure-sql/virtual-machines/windows/performance-guidelines-best-practices-checklist)
- [SQL VM storage configuration and expansion](https://learn.microsoft.com/azure/azure-sql/virtual-machines/windows/storage-configuration)
- [Managed disk types and Premium SSD v2 limits](https://learn.microsoft.com/azure/virtual-machines/disks-types)
- [SQL IaaS Agent extension](https://learn.microsoft.com/azure/azure-sql/virtual-machines/windows/sql-server-iaas-agent-extension-automate-management)
- [Automated Patching retirement notice](https://learn.microsoft.com/azure/azure-sql/virtual-machines/windows/automated-patching)
- [Azure Update Manager for SQL VMs](https://learn.microsoft.com/azure/azure-sql/virtual-machines/azure-update-manager-sql-vm)
- [SQL license model and Hybrid Benefit](https://learn.microsoft.com/azure/azure-sql/virtual-machines/windows/licensing-model-azure-hybrid-benefit-ahb-change)
- [SQL best practices assessment](https://learn.microsoft.com/azure/azure-sql/virtual-machines/windows/sql-assessment-for-sql-vm)
- [Microsoft Entra authentication prerequisites](https://learn.microsoft.com/azure/azure-sql/virtual-machines/windows/configure-azure-ad-authentication-for-sql-vm)

## Networking and prerequisites

- [Bastion overview and SKUs](https://learn.microsoft.com/azure/bastion/bastion-overview)
- [Bastion configuration, subnet, public IP](https://learn.microsoft.com/azure/bastion/configuration-settings)
- [Deploy Bastion in the portal](https://learn.microsoft.com/azure/bastion/quickstart-host-portal)
- [Bastion and NSG requirements](https://learn.microsoft.com/azure/bastion/bastion-nsg)
- [Network Watcher overview](https://learn.microsoft.com/azure/network-watcher/network-watcher-overview)
- [Network topology](https://learn.microsoft.com/azure/network-watcher/network-insights-topology)
- [IP flow verify](https://learn.microsoft.com/azure/network-watcher/ip-flow-verify-overview)
- [Connection troubleshoot](https://learn.microsoft.com/azure/network-watcher/connection-troubleshoot-overview)
- [Network Watcher permissions](https://learn.microsoft.com/azure/network-watcher/rbac-permissions)
- [VM platform metrics](https://learn.microsoft.com/azure/virtual-machines/monitor-vm-reference)
- [Boot diagnostics](https://learn.microsoft.com/azure/virtual-machines/boot-diagnostics)
- [Windows Serial console](https://learn.microsoft.com/troubleshoot/azure/virtual-machines/windows/serial-console-windows)
- [Explicit versus default outbound access](https://learn.microsoft.com/azure/virtual-network/ip-services/default-outbound-access)
- [VM-family quotas](https://learn.microsoft.com/azure/quotas/per-vm-quota-requests)
- [Resource provider registration](https://learn.microsoft.com/azure/azure-resource-manager/management/resource-providers-and-types)
- [Azure Pricing Calculator](https://azure.microsoft.com/pricing/calculator/)

## Backup and restore

- [Azure Backup SQL architecture](https://learn.microsoft.com/azure/backup/backup-azure-sql-database)
- [SQL backup tutorial](https://learn.microsoft.com/azure/backup/tutorial-sql-backup)
- [SQL backup prerequisites and network connectivity](https://learn.microsoft.com/azure/backup/backup-sql-server-database-azure-vms)
- [SQL backup support matrix](https://learn.microsoft.com/azure/backup/sql-support-matrix)
- [SQL database restore](https://learn.microsoft.com/azure/backup/restore-sql-database-azure-vm)
- [SQL IaaS Automated Backup to Blob](https://learn.microsoft.com/azure/azure-sql/virtual-machines/windows/automated-backup)
- [SQL Server BACKUP to URL](https://learn.microsoft.com/sql/relational-databases/backup-restore/sql-server-backup-to-url)
- [Soft delete for SQL in Azure VM](https://learn.microsoft.com/azure/backup/soft-delete-sql-saphana-in-azure-vm)
- [Immutable vault concepts](https://learn.microsoft.com/azure/backup/backup-azure-immutable-vault-concept)
- [Delete a Recovery Services vault](https://learn.microsoft.com/azure/backup/backup-azure-delete-vault)

## Tooling

- [Install Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli)
- [Install Terraform](https://developer.hashicorp.com/terraform/install)
- [HashiCorp VS Code extension](https://marketplace.visualstudio.com/items?itemName=HashiCorp.terraform)
- [AzureRM SQL virtual machine resource](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/mssql_virtual_machine)
- [AzureRM Windows VM resource](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/windows_virtual_machine)
- [AzureRM shutdown schedule resource](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/dev_test_global_vm_shutdown_schedule)
- [Store Terraform state in Azure Storage](https://learn.microsoft.com/azure/developer/terraform/store-state-in-azure-storage)
- [AzureRM backend](https://developer.hashicorp.com/terraform/language/backend/azurerm)
