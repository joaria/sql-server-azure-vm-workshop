# Lab 1 - Create a SQL Server VM in the portal

[Previous: prerequisites](00-prerequisites.md) | [Home](../README.md) |
[Next: Lab 2](02-portal-operations.md)

**Time:** 25 minutes plus provisioning. **Goal:** understand the Azure resources
behind a SQL Server installation. Portal labels may vary; use the settings below.

## 1. Create the network and explicit outbound path

1. In [Azure portal](https://portal.azure.com), open **Resource groups > Create**.
   Create `rg-sqlvm-lab-<initials>` in your approved region/subscription.
2. Open **Virtual networks > Create**. Use that group and region; name the VNet
   `vnet-sqlvm-lab-<initials>`, with address space `10.10.0.0/16`.
3. Create a subnet named `default`, range `10.10.0.0/24`.
   Keep the subnet private (no implicit default outbound access).
4. Open **NAT gateways > Create** in the same group/region. Name it
   `nat-sqlvm-lab-<initials>` and choose Standard.
5. Under outbound IP, create a Standard static public IP named
   `pip-nat-sqlvm-lab-<initials>`. Associate the gateway to the VNet's `default`
   subnet and create it.

Expected: a VNet, subnet, NAT Gateway, and public IP. NAT supplies outbound
connectivity for service endpoints and updates, not inbound access to the VM.
On-premises this role is often provided by an edge firewall.

## 2. Start the SQL VM wizard

Search **Azure SQL > SQL virtual machines > Create**, or search Marketplace
for **SQL Server 2022 Developer on Windows Server 2022**. Select the x64 Gen2
Developer image, then **Create**. Confirm that a **SQL Server settings** tab
is present; a plain Windows image is not the same deployment.

### Basics and disks

| Setting | Workshop value |
| --- | --- |
| Subscription/group/region | Your approved subscription, the lab group, same region |
| VM name | `vm-sqlvm-<initials>` |
| Availability | No infrastructure redundancy required (lab only) |
| Security | Trusted launch, Secure Boot and vTPM |
| Size | `Standard_E4bds_v5`; approved fallback `Standard_D4ds_v5` |
| Administrator | `azureadmin`, strong unique password; store it securely |
| Public inbound ports | **None** |
| Windows Hybrid Benefit | Off unless you hold qualifying licenses |
| OS disk | Premium SSD LRS, delete with VM |
| Additional data disks | Do not add here; configure on the SQL tab |

### Networking

- Select `vnet-sqlvm-lab-<initials>` and subnet `default`.
- Public IP: **None**. The NAT public IP is not attached to the VM.
- NIC NSG: Basic, public inbound ports None; accelerated networking enabled.
- Delete NIC with VM. Check the subnet still has the NAT Gateway association.

### Management, monitoring, and advanced

- Enable system-assigned managed identity for later identity discussions.
- Enable auto-shutdown, 19:00 in your own time zone; no notification email needed.
- Leave VM backup disabled; SQL-aware backup is in
  [Appendix B](appendix-b-sql-backup.md).
- Keep one patching mechanism only. The lab demonstrates legacy SQL Automated
  Patching; do not also enable scheduled Update Manager/automatic guest patching.
- Enable boot diagnostics with managed storage.
- Leave guest diagnostics, application health monitoring, extra extensions,
  VM applications, and custom data unconfigured.
- Recommended alert rules are optional and can incur costs.

Boot diagnostics helps with boot failures; host metrics are collected separately.

## 3. Configure the SQL Server settings tab

| Setting | Workshop value and reason |
| --- | --- |
| SQL network endpoint | **Private**, port 1433; no public SQL endpoint |
| SQL authentication | Enable, login `sqladmin`, a different strong password |
| Key Vault integration | Off for this lab |
| SQL license | PAYG metadata; Developer has no SQL license charge |
| Storage workload | OLTP |
| Data | **Premium SSD v1**, one 128 GiB disk (P10), `F:\data`, ReadOnly cache |
| Log | **Premium SSD v1**, one 64 GiB disk (P6), `G:\log`, no host cache |
| tempdb | Local SSD `D:\tempDb`, four equally sized data files |
| tempdb initial/growth | Data: 1024/256 MB per file; log: 1024/256 MB, if exposed |
| MAXDOP | 4 for this four-vCPU lab; not a universal tuning rule |
| Max server memory | Discuss/reserve memory for OS and agents; record actual setting |
| Collation | Keep default `SQL_Latin1_General_CP1_CI_AS` |
| Automated Patching | Sunday, 02:00, 60 minutes; demonstration only |
| Automated Backup | Disabled |
| Machine Learning Services | Disabled |

Select **Change configuration** to set storage. Check disk type carefully:
**Premium SSD v2 is not P10/P6 and does not support host caching.** If the portal
defaults to v2, change it to Premium SSD v1 for this workshop. If the image or
region does not offer these choices, stop and agree an equivalent configuration
with the instructor rather than guessing.

The local temporary disk is not durable. Store only tempdb there, never user
databases, backups, or encryption keys. A VM restart need not erase it, but a
host move/deallocation/resize can.

SQL Automated Patching retires **September 17, 2027**. It only covers updates
classified Important/Critical, not every SQL CU. Prefer Azure Update Manager for
new environments; do not schedule both. See the [references](appendix-d-references.md).

## 4. Deploy and inspect

1. Add tags `owner=<initials>`, `workshop=adp-sqlvm-lab`, `environment=lab`.
2. **Review + create**: inspect pricing, image, ports, disk types and sizes.
3. Select **Create**, wait for completion and for SQL IaaS extension provisioning.
4. Open the resource group, optionally showing hidden resource types.

Identify the VM, OS/data/log disks, NIC/private IP, NSG, VNet, SQL virtual machine
management resource, shutdown schedule, NAT Gateway, and NAT public IP.
The SQL management resource configures the instance through the SQL IaaS Agent
extension; it is not another compute instance and is not your backup vault.

## 5. Connect through Bastion

Follow [Appendix A](appendix-a-bastion.md). Use Developer from the VM's
**Connect** experience where supported. Otherwise deploy dedicated **Basic**
Bastion in this VNet, using `AzureBastionSubnet` = `10.10.2.0/26`.
Dedicated Bastion and its public IP must be in your lab group for easy cleanup.
Avoid a preselected higher-cost SKU unless explicitly approved.

Connect as `azureadmin` with the Windows password. This opens a remote desktop
in the browser; it does not connect SSMS on your laptop directly to SQL.

## 6. Verify SQL and storage

Inside the VM, open SSMS and connect to `localhost` with Windows authentication.
If SSMS is absent, use `sqlcmd -S localhost -E`, or install SSMS from Microsoft.
If the image's certificate is not trusted, SSMS **Trust server certificate** or
`sqlcmd -C` is a lab-only workaround; production needs a trusted TLS certificate.

Open [01-verify.sql](../scripts/sql/01-verify.sql) from GitHub in the VM and run it
in SSMS, or save it and run:

```powershell
sqlcmd -S localhost -E -b -i .\01-verify.sql
```

In elevated Windows PowerShell **inside the VM**:

```powershell
Get-StoragePool | Select-Object FriendlyName, Size, AllocatedSize
Get-VirtualDisk | Select-Object FriendlyName, NumberOfColumns, Interleave, Size
Get-Volume | Where-Object DriveLetter -in 'D','F','G' |
  Select-Object DriveLetter, FileSystemLabel, Size
fsutil fsinfo ntfsinfo F: | Select-String "Bytes Per Cluster"
```

Expected:

- SQL Server 2022 Developer is running.
- User database defaults are `F:\data` and `G:\log`; system databases can remain on C:.
- tempdb is on D:, with four data files on the original four-vCPU size.
- Data/log storage pools and volumes are present; NTFS cluster size is 65536 bytes.
- MAXDOP reflects your configured setting. Record actual memory/IFI settings.

**Checkpoint:** explain the purpose of each resource, connect without a VM public
IP, and verify data/log/tempdb placement before continuing to [Lab 2](02-portal-operations.md).
