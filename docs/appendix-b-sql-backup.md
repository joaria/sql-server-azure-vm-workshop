# Appendix B - How SQL Server backups work in Azure

[Workshop home](../README.md) | [Bastion appendix](appendix-a-bastion.md)

**Optional, additional time:** allow 45-60 minutes or more for protection setup,
backup, log coverage, and restore. Backup resources are **not deployed by the
root Terraform configuration**. Use the portal-built VM to avoid adding unmanaged
protection dependencies to Terraform cleanup.

This appendix is an optional connected exercise: the core lab adds no outbound
gateway. Before running it, arrange approved connectivity to the required backup,
storage and identity endpoints. If unavailable, use this appendix for architecture
discussion only; Bastion does not supply backup connectivity.

> A successful backup job is not a restore test. Finish by restoring to a new
> database name and checking the recovered data. Use synthetic data only.

## 1. Choose the backup product deliberately

| Method | Destination and owner | Appropriate use / distinction |
| --- | --- | --- |
| Azure Backup: **SQL in Azure VM**, stream-based | Recovery Services vault; Azure Backup workload extension | This exercise: database-aware full, differential, log, retention and point-in-time restore |
| SQL IaaS **Automated Backup** | Customer Azure Blob Storage; SQL Managed Backup | Separate SQL VM feature; not a Recovery Services vault policy |
| Native SQL `BACKUP TO URL` | Customer Blob Storage; DBA-managed credentials, jobs, retention, restores | Explicit DBA control; requires your own scheduling/monitoring |
| Azure VM backup | VM/disks under a VM backup policy | VM recovery; not a substitute for the SQL log-chain/PITR exercise |

Azure Backup also has SQL instance snapshot-based capabilities. Those have a
different scope, prerequisites and restore flow; this appendix uses **stream-based
SQL database backup**, not that feature. Check the current support matrix.

Choose **one SQL database backup owner** for this exercise. Do not enable SQL
IaaS Automated Backup, third-party SQL backups, or scheduled native SQL log/full
jobs alongside the Azure Backup SQL policy. Independent log backups can break
the expected log chain, and independent non-copy-only full backups affect the
differential base. Azure VM backup can coexist with SQL workload backup in
supported configurations; review the support matrix.

## 2. Stream-based backup architecture

```mermaid
flowchart TB
    Admin["Administrator<br/>Azure portal and Azure RBAC"]
    Service["Azure Backup service<br/>Policy, schedule, job monitoring"]
    subgraph SQLVM["SQL Server VM - no VM public IP"]
        DB["SQL database<br/>Durable F: data and G: log"]
        Plugin["AzureBackupWindowsWorkload<br/>Coordinator and SQL plugin"]
        Temp["D: tempdb<br/>Excluded from SQL backup"]
    end
    Egress["Required service connectivity / TCP 443<br/>Supplied separately by the environment"]
    subgraph Vault["Recovery Services vault - same region"]
        Store["Azure Backup managed backup storage<br/>Encryption and configured redundancy"]
        Points["Recovery points<br/>Full, differential and transaction log backups"]
    end
    Restore["Restore orchestration<br/>New database name and new file paths"]
    Target["Restored SQL database<br/>Validate rows and DBCC CHECKDB"]
    Admin -->|"Configure protection and request restore"| Service
    Service -.->|"Coordinates scheduled work"| Plugin
    DB -->|"Native SQL VDI backup stream"| Plugin
    Plugin -->|"Backup data; no local staging required"| Egress
    Egress -->|"Azure Backup and required storage endpoints"| Store
    Store -->|"Retained backup chain"| Points
    Points -->|"Selected time or recovery point"| Restore
    Restore -->|"Restore through workload extension"| Target
    Temp -.->|"Recreated by SQL Server; not protected as a database"| DB
```

The diagram shows logical control/data flow; it does not imply an inbound public
connection from the backup service to SQL. The workload extension uses required
Azure service endpoints over approved outbound connectivity. Bastion only carries
your admin desktop session and is **not in the backup data path**.

Azure Backup installs `AzureBackupWindowsWorkload`, with a coordinator and SQL
plugin. The plugin uses SQL's native Virtual Device Interface (VDI) to stream data
without a local backup staging disk. The virtual service account
`NT SERVICE\AzureWLBackupPluginSvc` needs SQL sysadmin permissions; Marketplace
SQL images integrate with SQL IaaS to configure this during discovery.
`NT AUTHORITY\SYSTEM` is used for discovery and needs the documented SQL access.
If discovery fails, follow the official permissions procedure rather than granting
broad rights to unrelated accounts.

The vault manages its backup storage; you do not create a Blob account for this
stream-based exercise. This is different from SQL IaaS Automated Backup.

## 3. Understand the recovery chain

```mermaid
flowchart LR
    F["Sunday full<br/>Database backup base"]
    D["Monday differential<br/>Changes since Sunday full"]
    L1["Log backup 10:00"]
    L2["Log backup 10:15"]
    PIT["Restore to 10:12<br/>Replay through requested time"]
    F -->|"Restore base"| D
    D -->|"Then required continuous logs"| L1
    L1 -->|"Unbroken chain"| L2
    L2 -->|"Stop within log coverage"| PIT
```

- Full: foundation for database recovery.
- Differential: cumulative changes since its full backup base.
- Transaction log: ordered log records for point-in-time recovery. Requires an
  appropriate recovery model and a continuous usable chain.
- `FULL` recovery plus an initial full backup establishes the basis for log backups.
  `SIMPLE` recovery cannot supply this point-in-time log restore scenario.
- tempdb is recreated, not backed up. Protect `master`, `model`, `msdb`, keys,
  certificates, logins and jobs according to a separate tested recovery plan.
- A 15-minute log schedule is a target RPO, not proof every last 15 minutes is
  recoverable. Failed jobs, stopped VMs or a broken chain can increase data loss.
- RTO depends on database size, restore throughput, target readiness and validation.
  A single VM with backups is not high availability.

## 4. Prerequisites and safeguards

1. Use the **portal lab VM**, running, with SQL online and extension healthy.
2. Obtain approval for backup charges and retention before creating a vault.
3. Register `Microsoft.RecoveryServices`. Create/manage the vault with suitable
   permissions. Restore requires Backup Operator on the vault and Contributor
   write access to source/target VMs per the restore documentation.
4. Confirm required outbound DNS/HTTPS to Azure Backup, Storage and identity
   endpoints using the
   [network prerequisites](https://learn.microsoft.com/azure/backup/backup-sql-server-database-azure-vms#establish-network-connectivity).
   This connectivity is not provisioned by the core lab. Confirm an approved path
   and effective NSG, proxy and firewall rules, or skip the hands-on backup exercise.
   Do not add a VM public IP or public SQL port to solve discovery.
5. Disable competing SQL backup schedules **on this disposable lab instance
   only**. Never stop customer production backup jobs for a workshop.
6. Understand soft delete, immutability, locks and multi-user authorization.
   Do not irreversibly lock a disposable lab vault. If organizational policy
   enforces retention, accept that the vault may remain after the workshop.

## 5. Create a synthetic database

Through Bastion, run [02-create-backup-demo.sql](../scripts/sql/02-create-backup-demo.sql)
in SSMS with Windows authentication. It deliberately creates a new database
and will error if `WorkshopBackupDemo` already exists; choose a fresh lab
instance or resolve that conflict without overwriting existing data.

Expected: `WorkshopBackupDemo` is in FULL recovery, data/log use the instance
defaults, and `dbo.RecoveryMarker` contains marker 1. No user database or
backup file belongs on D:.

## 6. Create the vault and discover SQL databases

1. In portal, open **Recovery Services vaults > Create** (also reachable from
   **Resiliency > Vault**). Choose **Recovery Services vault**, not a generic
   Backup vault.
2. Use name `rsv-sqlvm-lab-<initials>`, the portal lab resource group,
   the same region and subscription as the source VM.
3. Before protection, review backup storage redundancy under vault properties.
   Choose LRS for this disposable exercise if permitted; production DR may require
   GRS and additional settings. Redundancy cannot always be changed after protection.
4. Review security/retention settings with the instructor. Keep policy-required
   safeguards; do not assume immediate deletion will be possible.
5. From **Resiliency > Configure protection**, select **SQL in Azure VM**,
   choose the vault, then **Discover DBs in VMs > Start Discovery**.
   Older portal layouts expose this as **Vault > Backup > Azure > SQL Server in Azure VM**.
6. Select the exact portal lab VM and **Discover DBs**.
7. Wait for discovery, then confirm `WorkshopBackupDemo` appears.

Expected: the workload extension is installed, VM registered to the vault for
SQL workload protection, and the synthetic database is discoverable.
A VM already registered for SQL workload backup to another vault may not be
available; do not deregister a customer VM to proceed.

## 7. Configure protection and take a full backup

1. Select **Configure Backup > Add Resources** and choose only
   `WorkshopBackupDemo`.
2. Create a stream-based SQL policy named `policy-sqlvm-workshop`.
   Example: weekly full on Sunday at 01:00, differential on other days at 01:00,
   log every 15 minutes, with short lab retention such as 7 days where supported.
   Record the policy time zone and use portal-supported retention values.
3. Leave instance auto-protection **off** for this exercise so unrelated
   databases are not silently included. Discuss auto-protection for production.
4. Select **Enable Backup** and wait for protection configuration to succeed.
5. On the protected database, choose **Backup now > Full**.
   Wait for the **backup job** to complete successfully and a recovery point to appear.

Expected: a full backup exists. A configured policy alone is not evidence that
backup data was captured. Review backup job failures/alerts and the protected
item's status before proceeding.

## 8. Prove point-in-time recovery without overwriting the source

In the original database, **after** the full backup succeeds:

```sql
USE WorkshopBackupDemo;
INSERT dbo.RecoveryMarker (MarkerId, Note)
VALUES (2, N'Created after the full backup; recover this row');
SELECT SYSUTCDATETIME() AS TargetRestoreTimeUtc;
SELECT * FROM dbo.RecoveryMarker ORDER BY MarkerId;
```

Record a target time **after** marker 2 committed. Wait for at least one successful
log backup covering that time; a 15-minute schedule can take longer than 15 minutes
to produce a usable recovery range. Confirm the protected item's available
point-in-time range contains the recorded time, accounting for the portal's time
zone display. Do not proceed based only on elapsed wall-clock time.

Then simulate a mistake in the source:

```sql
USE WorkshopBackupDemo;
DELETE dbo.RecoveryMarker WHERE MarkerId = 2;
SELECT * FROM dbo.RecoveryMarker ORDER BY MarkerId;
```

Expected source state: only marker 1. Restore:

1. Protected database > **Restore** (or **Resiliency > Recover > SQL in Azure VM**).
2. Choose **Alternate Location**, not Original location. Select the same lab
   instance if offered, or another approved instance registered to the same vault.
3. Set restored name **`WorkshopBackupDemo_Restored`**. Do not select overwrite.
4. Select **Point in time**, the recorded time within successful log coverage.
5. In advanced settings, use **new, non-conflicting file names** on durable F:
   and G: (for example `F:\data\WorkshopBackupDemo_Restored.mdf` and
   `G:\log\WorkshopBackupDemo_Restored_log.ldf` in the portal lab).
   A different database name alone is not permission to overwrite source files.
6. Restore with recovery so the database comes online, and wait for job success.
7. Run [03-verify-restore.sql](../scripts/sql/03-verify-restore.sql) in SSMS.

Expected: source has marker 1; restored database has markers **1 and 2**.
The verification script raises an error if either expected marker is missing
or the source still contains marker 2. `DBCC CHECKDB` should report no errors.
Record actual restore duration and recovered time as evidence of observed RTO/RPO.

If log coverage is not available in the session, you may restore a full recovery
point as a fallback demonstration, but label it **full-backup restore only**:
it cannot recover marker 2 and does not satisfy this point-in-time checkpoint.
Do not run the PITR verification script and report success for that fallback.

## 9. Alternative: SQL IaaS Automated Backup to Blob

For comparison only; do not enable alongside the Azure Backup SQL policy above.

```mermaid
flowchart LR
    Settings["SQL VM resource<br/>Automated Backup settings"]
    SQL["SQL Managed Backup<br/>SQL Server VM"]
    Blob["Customer Azure Blob account<br/>Backup files and encryption artifacts"]
    DBA["DBA restore workflow<br/>Credentials, certificates, chain and validation"]
    Settings -.->|"Configures backup behavior"| SQL
    SQL -->|"Native backup to Blob over HTTPS"| Blob
    Blob -->|"Read backup chain"| DBA
```

This feature requires registered SQL IaaS management, suitable SQL version/edition,
and FULL recovery for target user databases. Configure a storage account, schedule,
retention metadata, and optional backup encryption through the SQL VM resource.
Securely retain any encryption certificate and password required to restore.
The current documentation notes that metadata retention does not itself delete
backup blobs; coordinate lifecycle rules with complete recoverable chains.
This option has no Recovery Services vault policy and uses a different restore
and retention workflow.

## Cleanup and retention

Perform this **before** [main cleanup](05-cleanup.md):

1. Confirm this is the disposable lab vault, not a shared production vault.
2. In protected SQL items, stop protection and choose the approved data-retention
   action. **Retain data** preserves recoverability and may continue charges;
   **delete backup data** is destructive and subject to vault safeguards.
3. Review both active and soft-deleted items. Enhanced/always-on soft delete or
   locked immutability can prevent immediate permanent deletion. Do not weaken
   organization safeguards to finish the lab.
4. After eligible items are removed, unregister the SQL workload VM/container
   under backup infrastructure/protected servers as directed by the portal.
5. Delete the lab vault/group only when permitted. If blocked by retention,
   document its exact resource ID, owner, retained items, earliest deletion date,
   and any ongoing cost; arrange authorized follow-up.
6. Account for the restored demo database, any separate restore target VM, and
   backup storage resources. Deleting the source VM alone does not delete vault data.

Checkpoint: explain the two backup architectures, identify the backup owner and
recovery chain, show a successful full/log backup and alternate-name restore,
and account for all retained data.
