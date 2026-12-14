# SQL Server on Azure VMs: hands-on workshop

Build and operate SQL Server 2022 Developer on Windows Server 2022, first in
the Azure portal and then with Terraform in VS Code. Designed for SQL Server
DBAs and engineers who want practical Azure infrastructure experience.

> **Non-production only.** Developer edition is not licensed for production.
> This is a learning environment, not an HA, DR, or production security design.
> Use synthetic data only. Azure resources incur charges.

## Start here

1. Complete [prerequisites](docs/00-prerequisites.md).
2. Follow the labs in order. Each has expected results and a checkpoint.
3. Always complete [cleanup](docs/05-cleanup.md), even if a lab fails.

| Module | Time | Outcome |
| --- | --- | --- |
| [Lab 1: build in the portal](docs/01-portal-deployment.md) | 25 min | SQL VM, storage layout, private connectivity |
| [Lab 2: operate in the portal](docs/02-portal-operations.md) | 20 min | Storage, patching, licensing, resizing, assessment, metrics |
| [Lab 3: deploy with Terraform](docs/03-terraform-deployment.md) | 30 min | Repeatable deployment, plan, state, verification |
| [Lab 4: operate with Terraform](docs/04-terraform-operations.md) | 20 min | Changes, drift, tags, power, shutdown schedule |
| [Lab 5: troubleshoot SQL VMs](docs/06-troubleshooting-lab.md) | 30 min | Connectivity, network rules, metrics, and VM recovery tools |
| [Cleanup](docs/05-cleanup.md) | 5 min + deletion time | Remove both environments |

Core workshop: **130 minutes**, excluding provisioning waits, prerequisites,
and optional appendix exercises. Labs 1-3 plus cleanup form an 80-minute session;
Labs 4 and 5 add 20 and 30 minutes, respectively.

## Customer access and reuse

This repository is public. Participants can read and clone it without an invitation.
Each participant clones the repository and uses their **own** Azure sign-in,
subscription, initials, passwords, and local Terraform state. Do not share the
instructor's GitHub credentials or deployment files containing customer values.

## Architecture

Each participant creates two independent environments. The diagram shows the
Terraform environment; the portal environment uses `10.10.0.0/16` instead.

```mermaid
flowchart TB
    User["Participant browser"]
    Entra["Azure portal and Microsoft Entra ID"]
    subgraph RG["Terraform resource group: rg-sqlvm-tf-INITIALS"]
        subgraph VNet["Virtual network: 10.20.0.0/16"]
            Bastion["Dedicated Basic Bastion - enabled by default<br/>AzureBastionSubnet: 10.20.2.0/26"]
            subgraph SQLSubnet["snet-sql: 10.20.1.0/24"]
                NSG["Subnet NSG<br/>Default VNet allow rules"]
                VM["SQL Server 2022 Developer<br/>Windows Server 2022<br/>Private NIC only"]
                Temp["D: local temporary SSD<br/>tempdb only"]
            end
        end
        OS["C: Premium SSD<br/>OS and SQL binaries"]
        Data["F: Premium SSD 128 GiB<br/>LUN 0, ReadOnly cache"]
        Log["G: Premium SSD 64 GiB<br/>LUN 1, no cache"]
        SQLResource["SQL virtual machine resource<br/>SQL IaaS Agent extension"]
        BastionIP["Standard static public IP<br/>Bastion endpoint only"]
    end
    User -->|"Sign in, authorize"| Entra
    User -->|"HTTPS 443"| BastionIP
    BastionIP -->|"Browser session"| Bastion
    Bastion -->|"RDP 3389 to private IP"| NSG
    NSG -->|"Permitted traffic"| VM
    VM --- OS
    VM --- Data
    VM --- Log
    VM --- Temp
    SQLResource -.->|"Configure SQL and storage"| VM
```

Dedicated **Basic Bastion is enabled by default** (`enable_bastion = true`) and
is billed while it exists. The SQL VM has no public IP. To use the shared
**Bastion Developer** alternative where supported, explicitly set
`enable_bastion = false` and connect through the portal.

The workshop provisions **no NAT Gateway or other explicit outbound gateway**.
The SQL subnet's outbound setting is left unspecified, as in the original
Terraform; this is not an outbound-deny policy or a guarantee of internet access.
Bastion is **not** an outbound gateway or a SQL database proxy. VM extensions,
updates, downloads, assessments, and the optional backup exercise may require
service connectivity supplied by the environment. The backup appendix describes
those requirements separately; no outbound infrastructure is added by this lab.

## Appendixes

- [Appendix A: how Azure Bastion works](docs/appendix-a-bastion.md):
  connection architecture, SKU choices, permissions, NSGs, and connection steps.
- [Appendix B: how SQL backups work](docs/appendix-b-sql-backup.md):
  architecture, backup choices, full/differential/log chains, and a backup/restore lab.
- [Appendix C: troubleshooting](docs/appendix-c-troubleshooting.md).
- [Appendix D: official references](docs/appendix-d-references.md).

## Repository contents

- Root Terraform files: the ready-to-run Lab 3 configuration.
- `terraform.tfvars.example`: sanitized starting values; copy locally before use.
- [SQL scripts](scripts/sql): verification and an optional synthetic backup demo.
- [Validation workflow](.github/workflows/validate.yml): Terraform formatting and
  validation only; no Azure credentials, deployments, or spending.

## About this adaptation

Adapted from the supplied, participant-tested *SQL Server on Azure Virtual
Machines - Day 1, Part 1 Hands-on Lab Guide* (November 2026).
The original document and local deployment history are not distributed here.
This customer workshop is not an official Microsoft training product.

The tested SQL image, disk layout, SQL registration, and patching example are
retained. Reusability corrections:

- Premium SSD **v1** (`Premium_LRS`) is used consistently: Premium SSD v2 has
  different performance settings and does not support host caching.
- No explicit outbound gateway is provisioned for this workshop.
- Dedicated Basic Bastion is enabled by default; there is no direct internet RDP option.
- Unused direct-RDP input variables were removed.
- Lab 4 is supplied as a full exercise, and its time is counted.
- Local variables, secrets, state, plans, and the original Git history are excluded.
- The provider lock file pins the tested AzureRM release; `~> 4.0` alone does not.

The SQL Automated Patching example retires **September 17, 2027**. It is retained
only to match the tested workshop; use Azure Update Manager for new production
designs and do not run overlapping patching tools.

Validation of this repository does not replace a deployment and restore rehearsal
in the customer's subscription. Region, quota, policy, permissions, image updates,
and portal labels can change.
