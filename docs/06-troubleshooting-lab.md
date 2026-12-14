# Lab 5 - Troubleshoot a SQL VM with Azure tools

[Previous: Lab 4](04-terraform-operations.md) | [Home](../README.md) |
[Next: cleanup](05-cleanup.md)

**Time:** 30 minutes maximum, including waiting for results. Use the portal
environment from Lab 1: `rg-sqlvm-lab-<initials>` and
`vm-sqlvm-<initials>`. Alternatively, use the Lab 3 Terraform environment:
`rg-sqlvm-tf-<initials>` and `vm-sqltf-<initials>`.

**Goal:** investigate a connection or performance symptom without guessing
which Azure resource is responsible. Portal labels can change.

## Before you start

- Sign in to the [Azure portal](https://portal.azure.com) with the workshop
  account. The selected VM must be running; its deployment and Basic Bastion
  should already be complete. This lab does not require both environments.
- Network Watcher must be enabled in the VM's region. Azure normally enables it
  when a VNet is created. The account needs the applicable
  [Network Watcher permissions](appendix-d-references.md#networking-and-prerequisites)
  on the relevant resources, including the regional Network Watcher. Ask the
  instructor if access is denied; do not change shared resources or roles.
- Boot diagnostics is enabled in the workshop deployments. Serial console
  requires suitable VM permissions and a password-based guest account; Windows
  must also have Special Administration Console (SAC) enabled. The workshop's
  Windows administrator account can be used if you choose to sign in, but this
  exercise does not require entering credentials.
- This exercise inspects settings and runs diagnostic probes; it does not
  change NSGs, install agents, create monitors, or restart the VM. Do not send
  a non-maskable interrupt (NMI). Existing VM, disk, and Bastion charges continue.
  Check current pricing before enabling additional monitoring.

If a result is slow or access is unavailable, record the error or use the
interpretation guidance, then move on within the section's time. Do not create
another VM, open public ports, or change security settings to make a test pass.

## 1. Find the SQL VM and its network (3 minutes)

1. Search for **Resource groups**, select your lab group, and find the
   **Virtual machine** and **SQL virtual machine** resources. They represent
   the same server in different management views: the former manages compute
   and networking; the latter manages SQL-specific integration.
2. Select the **Virtual machine**. On **Overview**, note its status, region,
   size, and private IP address. Confirm it has no public IP. If it is not
   running, record that fact and ask the instructor before starting it.
3. Open **Networking** or **Network settings** and follow the link to the
   network interface (NIC). Note the NIC, virtual network (VNet), subnet, and
   any associated network security group (NSG). A NIC connects the VM to a
   subnet; an NSG filters traffic using ordered allow and deny rules.

**Expected:** you can identify the private address and the Azure resources
involved in reaching SQL Server. A running VM does not by itself prove SQL
Server is running or accepting connections.

## 2. Visualize the path (5 minutes)

1. Search for **Network Watcher**. Under **Monitoring**, select **Topology**.
2. Select **Scope** and choose your subscription, lab resource group, and
   region; save the selection. Zoom in and select the VNet and its resources.
3. Locate the SQL VM, NIC, subnet/VNet, NSG, and Bastion host where shown.
   Trace the administrative path: browser to Bastion, then private RDP to the VM.
   Bastion is not a SQL database proxy or an outbound internet gateway.

**Expected:** the diagram helps you understand resource relationships, not
whether an application is healthy or a packet can reach it. Newly deployed
resources can take time to appear. If the diagram is incomplete, use the VM's
network settings from step 1 and continue.

## 3. Check effective rules and a SQL packet (7 minutes)

1. In **Network Watcher > Network diagnostic tools**, select **Effective security
   rules**. Select your subscription, lab group, VM, and NIC. Review inbound
   rules, including `AllowVnetInBound` and `DenyAllInBound`. Lower priority
   numbers are evaluated first. The portal lab may also have the Lab 2
   `Allow-SQL-From-VNet` rule.
2. Select **IP flow verify** under **Network diagnostic tools**. Choose the
   same running VM and NIC. Enter:

   | Packet field | Value |
   | --- | --- |
   | Direction / protocol | **Inbound** / **TCP** |
   | Local IP address, if requested | The SQL VM's private IP from step 1 |
   | Local port | `1433` |
   | Remote IP address | `10.10.2.10` for the portal lab; `10.20.2.10` for Terraform |
   | Remote port | `50000` |

3. Select **Verify IP flow**. Record **Access allowed** or **Access denied**,
   and the matching rule and NSG shown. The remote address is a *hypothetical*
   address in the workshop's Bastion subnet, not a claim about Bastion's actual
   IP or a real SQL client. Port `50000` represents a client-side source port.

**Expected:** with the workshop's default VNet rules, this example is normally
allowed; actual rules and policy determine your result. IP flow verify evaluates
applicable Azure security/admin rules for this packet, including NIC and subnet
NSGs. An allow result does **not** prove a route works, Windows Firewall allows
traffic, SQL is listening, or a login will succeed. Investigate an unexpected
deny with the instructor; do not edit a rule.

## 4. Test a connection path (5 minutes)

1. In **Network Watcher > Network diagnostic tools**, select **Connection
   troubleshoot**. If the portal offers the workshop's **Azure Bastion** as a
   source, select it. For the destination, select your SQL **virtual machine**.
2. Select **TCP**, destination port `3389` (RDP), and leave the source port
   blank. Run the available connectivity diagnostic tests. Do not select any
   option that installs an extension or creates a persistent monitor.
3. Review the result and its details: **Reachable** or **Unreachable**, failed
   probes, and any reported hop, route, NSG, guest firewall, or listener issue.

**Expected:** a reachable result provides evidence for this tested RDP path at
that time, not proof that SQL port `1433` or SQL authentication works. If
unreachable, record the reported issue and where it occurs; do not assume the
NSG is the cause. If Bastion is unavailable as a source, the test is blocked,
or it does not finish in time, record that limitation and continue. Do not use
the SQL VM as both source and destination as a substitute for the Bastion path.

## 5. Read basic performance metrics (5 minutes)

1. Return to the **Virtual machine** resource, then select **Monitoring >
   Metrics**. Select the last hour and the VM's standard metrics namespace.
2. Chart **Percentage CPU** with **Average** aggregation. Add **Data Disk IOPS
   Consumed Percentage** and, if available, **VM Uncached Bandwidth Consumed
   Percentage**. Split the data disk metric by **LUN** if offered. Compare the
   LUNs with **VM > Disks**; Lab 2 may have added another data disk.
3. Note the time range and any sustained high values. An idle lab may show
   little activity or no data for a recently started VM; that is not a capacity
   test. Near-limit consumed percentages can suggest a disk or VM I/O constraint,
   but correlate with workload, disk latency, and guest/SQL evidence.

**Expected:** you can distinguish CPU usage from disk-level and VM-level I/O
limits. These are Azure platform metrics, not SQL query wait statistics or a
direct measurement of SQL Server memory. Guest and SQL performance counters
require separate collection; do not enable agents or paid services in this lab.

## 6. Inspect boot diagnostics and Serial console (5 minutes)

1. On the **Virtual machine**, open **Help > Boot diagnostics**. Inspect the
   screenshot and serial log if available. These provide clues about boot and
   OS state; a screenshot is not an interactive desktop.
2. Open **Help > Serial console**. If the console opens, press **Enter** and
   look for the Windows `SAC>` prompt. Do not enter credentials or commands.
   The console provides a text-based recovery path independent of the VM's
   network connection; a working guest and suitable permissions still matter.
3. If the console is blank or access is denied, record the message. Check the
   prerequisites with the instructor; do not enable SAC, reset passwords, change
   boot settings, or restart the VM during this timed lab.

**Expected:** you know where to find boot evidence and an alternative recovery
console when normal RDP access fails. Close the console when finished.

## Checkpoint

For a report of "SQL is unreachable," identify the VM and private IP, describe
which Azure rule was evaluated, and state what still needs checking: route,
Windows Firewall, SQL listener/service, and authentication. For "SQL is slow,"
name a CPU and an I/O metric and explain why SQL/guest evidence is also needed.
Record a redacted error, resource name, and time for the instructor; do not
share passwords, private customer data, or sensitive diagnostic output.

Continue to [cleanup](05-cleanup.md).
