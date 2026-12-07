# Lab 2 - Manage the SQL VM in the portal

[Previous: Lab 1](01-portal-deployment.md) | [Home](../README.md) |
[Next: Lab 3](03-terraform-deployment.md)

**Time:** 20 minutes plus operations. Work only in `rg-sqlvm-lab-<initials>`.
Do not make these portal changes to the Terraform environment.

## 1. Tour SQL management and extend storage

1. Open **SQL virtual machines > vm-sqlvm-<initials>**. Note version, edition,
   license, storage, updates, backups, security and assessment blades.
2. Open **Storage configuration > Data storage > Extend**.
3. Add a same-type, same-size data disk and apply. This is the extension-managed
   storage-pool expansion path, not a request to shrink or blindly resize a pool member.
4. Verify F: capacity in Windows and rerun the Lab 1 storage commands.

Expected: when supported by the extension-managed layout, the new disk joins
the data pool and increases F: capacity. If the pool is identified as custom,
stop and follow the storage documentation; do not improvise a pool change.
Additional disks add cost and may add performance, but the VM's aggregate I/O
limits still apply.

## 2. Review licensing, patching, and security

- **License:** locate PAYG, Azure Hybrid Benefit, and HA/DR options. Do not change
  Developer edition. Hybrid Benefit is a license eligibility attestation, not a
  free performance switch. Windows and SQL benefits are separate.
- **Updates:** if legacy Automated Patching is available, set Saturday, 23:00,
  90 minutes and apply. Note Update Manager as the long-term alternative;
  do not enable a second scheduler during this exercise.
- **Security configuration:** review Defender for SQL costs and Entra
  authentication prerequisites. Do not enable paid features or grant tenant-wide
  permissions without approval. Managed identity alone does not configure SQL
  Entra authentication.

Expected: the lab's patch window is updated; you can explain license and
security choices without changing production entitlements.

## 3. Optional: best practices assessment

This may take longer than the lab; queue it and review later.

1. With approval, create **Log Analytics workspace**
   `log-sqlvm-lab-<initials>` in the portal lab group and same subscription.
2. Ensure you have the workspace and VM permissions documented in the
   [assessment reference](appendix-d-references.md). Contributor at subscription
   scope covers the resource changes; scoped deployments need appropriate roles.
3. In the SQL management resource, open **SQL best practices assessments**,
   select **Enable**, choose the existing workspace and lab group for agent
   resources, and set a weekly schedule.
4. Wait until enabled, then **Run assessment**.

Expected: a run is queued and, after completion, results show findings by severity.
No findings or a queued run is not proof of production readiness. Agent resources
and ingested logs can incur charges.

## 4. Power operations and resizing

1. On the **Virtual machine** resource, select **Stop** and confirm.
2. Wait for **Stopped (deallocated)**, then **Start**.
3. Select **Restart** after it is running; reconnect and verify tempdb on D:.
4. Open **Size** and choose `Standard_E8bds_v5` only if you have quota and budget;
   otherwise inspect the choices without applying.
5. If resizing, expect downtime. Some sizes require deallocation first.
   Return to `Standard_E4bds_v5` afterward if practical.

Guest shutdown and `az vm stop` are not the same as deallocation. Keep a size
with a local temp disk; switching between disk/no-disk sizes is not supported
as a simple resize. MAXDOP, memory and tempdb file settings require review after
a size change; they do not automatically become optimal.

## 5. NSGs, shutdown, tags, and monitoring

1. Review **VM > Auto-shutdown**, time and time zone.
2. Open the VM NSG and inspect `AllowVnetInBound` (65000) and `DenyAllInBound`
   (65500). No internet RDP or SQL rule should exist.
3. Add a demonstration inbound rule: priority 310, TCP, source service tag
   `VirtualNetwork`, destination port 1433, Allow, name `Allow-SQL-From-VNet`.
   This is redundant under default VNet rules, not a security hardening step.
   Effective rules at **both** NIC and subnet, plus Windows Firewall, must permit
   a connection.
4. Tag both resource group and VM: `owner=<initials>`,
   `workshop=adp-sqlvm-lab`, `environment=lab`. Group tags are not inherited
   automatically.
5. In **All resources**, filter by your owner tag; notice untagged resources disappear.
6. On the VM, **Monitoring > Metrics**, chart **Percentage CPU**,
   **Data Disk IOPS Consumed Percentage**, and **VM Uncached Bandwidth Consumed
   Percentage**, where available.

Expected: the NSG rule and tags are visible. Metrics may be nearly idle with no
workload; absence of load is not proof that the storage can meet production demand.
High consumed percentages can identify disk or VM-level throttling.

**Checkpoint:** explain storage expansion, PAYG/AHB, patch ownership,
deallocation versus shutdown, resize downtime, tags, and VM/disk performance caps.
Continue to [Lab 3](03-terraform-deployment.md).
