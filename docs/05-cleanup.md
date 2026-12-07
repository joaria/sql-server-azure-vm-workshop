# Cleanup - complete even if a lab failed

[Previous: Lab 4](04-terraform-operations.md) | [Workshop home](../README.md)

**Destructive:** this permanently removes your lab VMs and disks. Confirm the
subscription, exact group names, ownership, and contents before each deletion.
Never delete a shared VNet, Bastion, vault, workspace, or another participant's group.

## 1. Optional SQL backup resources first

If you completed Appendix B, use its
[cleanup procedure](appendix-b-sql-backup.md#cleanup-and-retention).
Stop protection appropriately, unregister workload containers when permitted,
and resolve vault retention/deletion constraints **before** deleting the source VM.
Retained or soft-deleted backups can outlive the lab and block vault deletion.
Never bypass locked immutability or organization retention policy.

## 2. Delete the portal environment

Open `rg-sqlvm-lab-<initials>` in the portal. Review its contents, then
**Delete resource group**, enter the exact name, and confirm.

This removes lab-owned Bastion/public IP, assessment workspace and shutdown
schedule if they were created in that group. Check separately for anything
created elsewhere; leave shared services alone.

## 3. Destroy the Terraform environment

In the original clone, with its local state and variables:

```powershell
az account show --query "{name:name,id:id}" -o table
terraform plan -destroy
terraform destroy
```

Review the destroy plan, then type `yes` only for your own resources.
Keep local `operations.tf` from Lab 4 so its resources are included in the plan.

If deletion fails, read the specific error. Common causes: resource locks,
manually created resources, protected backups, or policy. Remove only your
approved unmanaged resources and retry. Do not disable resource-group safety
checks or delete state to force a successful-looking result.

## 4. Verify exact group deletion and residual charges

Replace `jd` with your initials:

```powershell
$portalGroup = "rg-sqlvm-lab-jd"
$terraformGroup = "rg-sqlvm-tf-jd"
az group exists --name $portalGroup
az group exists --name $terraformGroup
az resource list --tag owner=jd --query "[].{name:name,type:type,group:resourceGroup}" -o table
terraform state list
```

Expected: both `az group exists` calls return **false**, Terraform state list is
empty, and any remaining owner-tagged resources are accounted for. Tags alone
are not exhaustive: check vaults, public IPs, Bastion, workspaces, locks,
and any intentionally retained backups. Cost Management data can lag.

Leave Azure-created shared `NetworkWatcherRG` resources alone.

After successful cleanup, remove password environment variables from the terminal:

```powershell
Remove-Item Env:\TF_VAR_admin_password
Remove-Item Env:\TF_VAR_sql_password
```

Delete only your known local saved plan files if any remain. Treat state backups
as sensitive according to your organization's handling policy. Do not delete
working state until Azure resource cleanup is confirmed.

## Portal versus Terraform recap

| Task | Portal | Terraform / CLI |
| --- | --- | --- |
| Image and size | VM wizard / Size | Image reference, `vm_size` |
| Storage | SQL storage configuration | Managed disks, attachments, SQL storage configuration |
| Private admin access | Deploy Basic Bastion, then VM Connect / Bastion | Basic Bastion enabled by default |
| Outbound connectivity | No outbound gateway added | No outbound gateway added; existing environment governs connectivity |
| Patching | SQL Updates | `auto_patching`; migrate to Update Manager before retirement |
| SQL license metadata | SQL license settings | `sql_license_type`; review replacement semantics |
| SQL-aware backups | SQL in Azure VM / Recovery Services vault | Appendix B is portal-only, not provisioned here |
| Configuration drift | Activity log / manual review | `terraform plan` |
| Delete owned resources | Delete exact lab group | `terraform destroy` plus unmanaged-resource review |
