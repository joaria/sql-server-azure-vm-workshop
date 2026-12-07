# Prerequisites

[Workshop home](../README.md) | Next: [Lab 1](01-portal-deployment.md)

## 1. Access and scope

- Use an approved non-production Azure subscription and synthetic data.
- Contributor on the subscription is the simplest workshop permission model.
  Resource-group-only users need an administrator to pre-register providers and
  arrange both lab groups; the supplied Terraform creates its own group.
- Azure policy must permit a public IP for dedicated Basic Bastion, which is
  enabled by default. A VM public IP is not required. No NAT Gateway or other
  explicit outbound gateway is provisioned by this workshop.
- Portal/Bastion access also needs the permissions in
  [Appendix A](appendix-a-bastion.md). Optional backup and assessment exercises
  need their additional roles and administrator approval.
- Reserve at least 8 family vCPUs for two E4bds_v5 VMs in one region; allow 12
  if you resize one to E8bds_v5 while retaining the other.

Choose unique **2-4 lowercase letters** for `initials`. Coordinate in a shared
subscription: initials alone are not a global uniqueness guarantee.

| Environment | Resource group | VM | VNet |
| --- | --- | --- | --- |
| Portal | `rg-sqlvm-lab-<initials>` | `vm-sqlvm-<initials>` | `10.10.0.0/16` |
| Terraform | `rg-sqlvm-tf-<initials>` | `vm-sqltf-<initials>` | `10.20.0.0/16` |

Use the same approved region throughout. Examples use `westus2`; the tested local
configuration also used an instructor-selected region. Check current availability
instead of assuming a region or VM size is available.

## 2. Tools and sign-in

Install VS Code, its HashiCorp Terraform extension, Git, Azure CLI, and Terraform
1.6 or later. Use a PowerShell terminal in VS Code. SSMS or `sqlcmd` is needed
**inside the VM**, not on your workstation for private SQL access.

```powershell
git --version
az version
terraform version
az login
az account set --subscription "<your-subscription-id>"
az account show --query "{name:name,id:id,state:state}" -o table
```

Expected: the correct subscription, `Enabled`, and working CLI tools. Never paste
tokens, passwords, or full Terraform state into an issue.

## 3. Check quota, image, and resource providers

```powershell
$location = "westus2"
az vm list-usage --location $location -o table
az vm list-skus --location $location --size Standard_E4bds_v5 --all -o table
az vm image show --location $location `
  --urn MicrosoftSQLServer:sql2022-ws2022:sqldev-gen2:latest `
  --query "{publisher:publisher,offer:offer,sku:sku}" -o table

foreach ($provider in @(
  "Microsoft.Compute", "Microsoft.Network",
  "Microsoft.Storage", "Microsoft.SqlVirtualMachine"
)) {
  az provider register --namespace $provider
  if ($LASTEXITCODE -ne 0) { throw "Provider registration failed: $provider" }
  az provider show --namespace $provider --query registrationState -o tsv
}
```

Wait until every provider reports `Registered`; `Registering` is not ready yet.
Registration requires subscription permissions. The Terraform provider is set
to **not auto-register** providers.

Optional exercises need `Microsoft.OperationalInsights` (assessment),
`Microsoft.Insights` (monitoring), `Microsoft.DevTestLab` (shutdown schedule),
and `Microsoft.RecoveryServices` (Azure Backup). Ask your administrator to
register the applicable providers before those exercises.

`Standard_E4bds_v5` has a local temporary disk for tempdb; `Standard_D4ds_v5`
is a possible fallback after checking availability and quota. Do not select
`D4s_v5`: it has no local temporary disk and does not match this storage design.

## 4. Plan connectivity before deployment

- Workstation to portal/Bastion: outbound HTTPS TCP 443.
- Bastion to VM: private RDP TCP 3389; no internet-facing RDP rule.
- Dedicated **Basic Bastion** is the default in both deployment walkthroughs;
  budget for its host and public IP. Terraform sets `enable_bastion = true`.
- No guest outbound gateway is added. This does not block all outbound traffic:
  actual connectivity depends on Azure subnet defaults and existing network policy.
  VM extension provisioning, updates, downloads, and optional assessments/backups
  may require approved service access. If that access is unavailable, skip optional
  connected exercises; resolve provisioning failures with the instructor rather
  than assuming that Bastion supplies egress.
- As an alternative only, set `enable_bastion = false` if you intend to use
  **Bastion Developer** and have verified its availability in your region.

## 5. Understand costs and cleanup

Developer edition has no SQL license charge, but Windows VM compute, disks,
public IPs, dedicated Bastion, backup, monitoring, and data transfer
can all be billed. Use the
[Azure Pricing Calculator](https://azure.microsoft.com/pricing/calculator/)
for your region; no fixed workshop price is assumed.

- Deallocation stops compute billing, **not** disk, Bastion, or backup charges.
- Dedicated Bastion bills even with no active sessions.
- Stopping Windows from inside the guest can leave compute allocated and billed.
- Auto-shutdown is useful but is not a substitute for resource deletion.
- Backup soft delete or immutability can prevent immediate vault deletion.
  Understand [backup cleanup](appendix-b-sql-backup.md) before enabling protection.

Checkpoint: access, quota, providers, tools, region, connectivity, budget, and
unique names are confirmed. Continue to [Lab 1](01-portal-deployment.md).
