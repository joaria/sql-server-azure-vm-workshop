# Lab 4 - Manage the SQL VM with Terraform

[Previous: Lab 3](03-terraform-deployment.md) | [Home](../README.md) |
[Next: Lab 5](06-troubleshooting-lab.md)

**Time:** 20 minutes plus operations. Work only in your Terraform environment.
Keep the Lab 3 password environment variables available.

For each change: edit, `terraform fmt`, `terraform validate`, `terraform plan`,
review, then `terraform apply`. Do not apply a plan with unexpected replacement
or deletion. Do not use `-auto-approve`.

## 1. Resize compute

1. If quota/budget permit, set `vm_size = "Standard_E8bds_v5"` in local
   `terraform.tfvars`.
2. Plan. Expect a VM size change and downtime, not a new unrelated deployment.
3. Apply and verify VM size in the portal/CLI. Reconnect and verify SQL/tempdb.
4. Review MAXDOP, memory, and tempdb counts; they are not automatically tuned.
5. Return to E4bds_v5 with another reviewed plan/apply when finished.

If quota is insufficient, make this a plan-only exercise and restore the
original value. Keep a size with a local temporary disk.

## 2. Explore storage growth safely

Set `data_disk_size_gb = 256` locally and inspect the plan; this increases the
managed disk size, **not necessarily the Windows storage pool/virtual disk/volume**.
Shrinking a managed disk afterward is not supported.

For the timed workshop, make this **plan-only**, then restore 128. Compare it
with Lab 2's extension-managed add-disk operation. Do not claim F: grew merely
because the Azure disk property changed. Actually growing an extension-managed
storage pool requires a separate, supported guest/SQL-storage procedure and
verification; see the storage reference.

## 3. Patching, license metadata, and tags

1. Set `patch_day = "Saturday"`, `patch_start_hour = 23`,
   `patch_window_minutes = 90`, then plan/apply.
2. Confirm **SQL virtual machines > Updates** reflects the change.
3. Read `sql_license_type = "PAYG"` in `main.tf`. Do not change Developer licensing.
   If demonstrating a hypothetical change, plan only: changing this field can
   replace the **SQL management resource**, not necessarily the compute VM.
   Revert before applying. Never claim Hybrid Benefit without eligible licenses.
4. Add a tag map in your local tfvars, preserving the existing defaults:

```hcl
tags = {
  workshop    = "adp-sqlvm-lab"
  environment = "lab"
  costcenter  = "training"
}
```

Apply and verify tags on the VM. `owner` is merged from your initials in
`local.tags`. Not every Azure resource type supports tags.

## 4. Add an auditable SQL NSG rule

Create a local `operations.tf` beside `main.tf` and add:

```hcl
resource "azurerm_network_security_rule" "sql_from_vnet" {
  name                        = "Allow-SQL-From-VNet"
  priority                    = 310
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "1433"
  source_address_prefix       = "VirtualNetwork"
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.lab.name
  network_security_group_name = azurerm_network_security_group.sql.name
}
```

Plan/apply and verify the rule. Like Lab 2, this is redundant with
`AllowVnetInBound`, not a least-privilege implementation. Do not add a public RDP
or SQL rule. Do not combine inline NSG rules with standalone rule resources.

## 5. Add auto-shutdown

Ensure `Microsoft.DevTestLab` is registered. Append to your local `operations.tf`:

```hcl
resource "azurerm_dev_test_global_vm_shutdown_schedule" "lab" {
  virtual_machine_id    = azurerm_windows_virtual_machine.sql.id
  location              = azurerm_resource_group.lab.location
  enabled               = true
  daily_recurrence_time = "1900"
  timezone              = "UTC"
  tags                  = local.tags

  notification_settings {
    enabled = false
  }
}
```

Change UTC to the approved Windows time zone identifier if required. Plan/apply.
Expected: VM **Auto-shutdown** shows 19:00 in the selected time zone. This does
not stop billing for disks, Bastion, or retained backups.

## 6. Power operations and drift

```powershell
$rg = terraform output -raw resource_group_name
$vm = terraform output -raw vm_name
az vm deallocate -g $rg -n $vm
az vm get-instance-view -g $rg -n $vm `
  --query "instanceView.statuses[].displayStatus" -o table
az vm start -g $rg -n $vm
```

Expected: **VM deallocated**, then running. Terraform is not the day-to-day
power scheduler; configuration remains in code while operational power commands
are separate.

To demonstrate drift, change only the **VM's** `environment` tag to `drift-demo`
in the portal. Run `terraform plan`. It should propose restoring `lab`.
Review/apply, then verify the tag. Do not delete the VM or edit SQL storage
to demonstrate drift.

## 7. Inspect safely

```powershell
terraform state list
terraform output
terraform plan
```

Expected: known resource addresses, non-secret outputs, final **No changes**.
State inspection commands that dump attributes can expose secrets; do not share
their output. Continue to [Lab 5](06-troubleshooting-lab.md), then the optional
[backup appendix](appendix-b-sql-backup.md) or [cleanup](05-cleanup.md).
