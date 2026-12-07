# Lab 3 - Create a SQL VM with Terraform in VS Code

[Previous: Lab 2](02-portal-operations.md) | [Home](../README.md) |
[Next: Lab 4](04-terraform-operations.md)

**Time:** 30 minutes plus deployment. This creates a second independent
environment, `rg-sqlvm-tf-<initials>`. Do not reuse the portal group or its state.

## 1. Get the code and select the subscription

Obtain repository access from your instructor, then:

```powershell
Set-Location C:\labs
git clone https://github.com/joaria/sql-server-azure-vm-workshop.git
Set-Location .\sql-server-azure-vm-workshop
code .
az login
az account set --subscription "<your-subscription-id>"
az account show --query "{name:name,id:id}" -o table
Copy-Item .\terraform.tfvars.example .\terraform.tfvars
```

Create `C:\labs` first if it does not exist. Keep this terminal open for the
remaining commands; environment variables are scoped to its process.

Edit your **local** `terraform.tfvars`:

```hcl
subscription_id = "<your-subscription-id>"
location        = "westus2"
initials        = "jd"
vm_size         = "Standard_E4bds_v5"
enable_bastion  = true
```

Use your unique initials and approved region. The file is deliberately ignored.
`enable_bastion = true` is the default and deploys paid dedicated Basic Bastion.
Do not manually deploy another dedicated host in this Terraform VNet.
Only set it to `false` if you deliberately choose an alternative such as Bastion
Developer and have confirmed its availability.

## 2. Read the configuration

| File | Purpose |
| --- | --- |
| [providers.tf](../providers.tf) | Terraform minimum, AzureRM 4.x, subscription, manual provider registration |
| [variables.tf](../variables.tf) | Inputs, defaults, sensitive passwords, initials validation |
| [main.tf](../main.tf) | Group, VNet, SQL subnet/NSG, VM, disks, attachments, SQL registration |
| [network.tf](../network.tf) | Dedicated Basic Bastion, its subnet and public IP; enabled by default |
| [outputs.tf](../outputs.tf) | Group, VM, private IP, SQL resource ID |
| [.terraform.lock.hcl](../.terraform.lock.hcl) | Exact provider version; Windows x64, Linux x64 and macOS ARM64 checksums |
| [.gitignore](../.gitignore) | Excludes local values, state, plans and credentials |

The VM uses the SQL 2022 Developer Gen2 image with Trusted Launch. LUN 0 is
128 GiB Premium SSD data with ReadOnly cache; LUN 1 is 64 GiB log with no cache.
The SQL IaaS Agent configures `F:\SQLData`, `G:\SQLLog`, and `D:\TempDb`.
Dependencies ensure disks are attached before SQL storage configuration and the
subnet NSG is associated before VM creation. No NAT or explicit outbound gateway
is created. The subnet's outbound setting is left unspecified, as in the original
Terraform; service access is environment-dependent, not guaranteed or denied here.

Unlike the portal lab, this tested Terraform baseline does **not** explicitly
set MAXDOP, max server memory, initial tempdb sizes, managed identity or a shutdown
schedule. Inspect the resulting settings; do not assume portal and Terraform
defaults are identical. Lab 4 adds a shutdown schedule as an exercise.

The subnet NSG keeps the provider's default rules, including broad VNet inbound
access. It is not a production least-privilege policy. Dedicated Bastion can use
that default allowance; no public RDP rule is created.

## 3. Supply passwords without echoing them

In the same PowerShell terminal:

```powershell
$vmSecret = Read-Host "Windows admin password" -AsSecureString
$sqlSecret = Read-Host "SQL login password (different from Windows)" -AsSecureString
$env:TF_VAR_admin_password = [System.Net.NetworkCredential]::new("", $vmSecret).Password
$env:TF_VAR_sql_password = [System.Net.NetworkCredential]::new("", $sqlSecret).Password
Remove-Variable vmSecret, sqlSecret
```

Use unique passwords, at least 12 characters with upper/lowercase, digits and
symbols, meeting Azure's current requirements. Store them in an approved password
manager. Environment variables contain plaintext for Terraform to read; do not
print them, share a process dump, or use a shared terminal.

`sensitive = true` redacts normal CLI output, **not state or saved plan contents**.
State and plans must stay private even in a private GitHub repository.

## 4. Initialize, validate, plan, and apply

```powershell
terraform init -lockfile=readonly
terraform fmt -check
terraform validate
terraform plan -out=tfplan
```

Stop on any command error. Expected: initialization succeeds, formatting passes,
and validation says the configuration is valid. Review the saved plan:

- Only your new lab resources and expected names/region.
- No replacement/deletion of existing customer resources.
- VM NIC has **no public IP**.
- Dedicated Basic Bastion, its subnet and public IP are present by default,
  including their costs.
- No NAT Gateway, NAT public IP or outbound gateway associations.

The original SQL baseline contains 12 resources; dedicated Bastion adds three,
for **15 resources by default**. Explicitly disabling Bastion returns to 12.
Counts change if you add Lab 4 exercises; review resource identities and actions,
not just totals.

If you already applied the earlier repository version, an existing local
`enable_bastion = false` overrides the new default: change it to `true`. A plan
against that older deployment also proposes removing the four NAT-related
resources. Review the impact on any service connectivity before applying.

Only after reviewing:

```powershell
terraform apply tfplan
Remove-Item -LiteralPath .\tfplan
terraform output
```

Applying a saved plan does not ask for confirmation again. Allow the SQL
extension to finish; do not interrupt it just because Windows is already running.
`latest` tracks the current image for this SKU; the provider lock does not pin the
Marketplace image. Rehearse with the current image before each delivery.

## 5. Verify the actual outcome

```powershell
$rg = terraform output -raw resource_group_name
$vm = terraform output -raw vm_name
az vm get-instance-view -g $rg -n $vm `
  --query "instanceView.statuses[].displayStatus" -o table
az vm extension list -g $rg --vm-name $vm `
  --query "[].{name:name,state:provisioningState}" -o table
az network nic show -g $rg -n "nic-sqlvm-tf-jd" `
  --query "ipConfigurations[].{privateIP:privateIPAddress,publicIP:publicIPAddress.id}" -o table
```

Replace `jd` in the NIC command with your initials. Expected: running VM,
successful extensions, private address, empty public IP field.

Connect with [Bastion](appendix-a-bastion.md), then run
[01-verify.sql](../scripts/sql/01-verify.sql) **inside the VM**. Confirm:

- Correct SQL edition/version.
- Default user data/log paths `F:\SQLData` and `G:\SQLLog`.
- tempdb on `D:\TempDb`; record actual file counts/sizes and SQL configuration.
- F:/G: volumes, caching, and 64 KB NTFS allocation units as in Lab 1.

Finally run `terraform plan`: expected **No changes** before Lab 4. If there are
changes, inspect them and the [troubleshooting appendix](appendix-c-troubleshooting.md);
do not blindly reapply.

## 6. Understand and protect state

Terraform maps resource addresses to Azure IDs in local `terraform.tfstate`.
Never delete state as a way to fix drift: Terraform would lose ownership of the
existing resources. Do not publish state, plans, or `terraform show -json` output.

For a team, pre-provision an Azure Storage backend with restricted RBAC,
network controls, encryption, and locking. Use Microsoft Entra authentication;
see the [state reference](appendix-d-references.md). Backend migration is outside
this workshop; do not add a backend block pointing to nonexistent storage.

**Checkpoint:** apply succeeded, actual SQL/storage verified, no unexpected drift,
and local state is private. Continue to [Lab 4](04-terraform-operations.md), or
[cleanup](05-cleanup.md) for the shorter session.
