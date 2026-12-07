# Appendix A - How Azure Bastion works

[Workshop home](../README.md) | [SQL backup appendix](appendix-b-sql-backup.md)

## Dedicated Bastion connection architecture

This diagram is for a **regular public-endpoint Basic/Standard/Premium**
deployment. Developer uses shared infrastructure; Premium private-only
deployments have a different ingress design.

```mermaid
flowchart LR
    Browser["Participant browser"]
    Identity["Microsoft Entra ID<br/>Portal sign-in and Azure RBAC"]
    PIP["Bastion public IP<br/>Standard, static"]
    subgraph VNet["Workshop virtual network"]
        subgraph BastionSubnet["AzureBastionSubnet: /26 or larger"]
            Bastion["Azure Bastion<br/>Managed RDP and SSH service"]
        end
        subgraph Workload["SQL subnet"]
            NSG["Effective subnet and NIC NSGs"]
            Guest["Windows RDP service<br/>Private IP only<br/>Guest firewall and Windows login"]
            SSMS["SSMS inside the VM"]
            SQL["Local SQL instance"]
        end
    end
    Browser -->|"1. Sign in and authorize"| Identity
    Browser -->|"2. Encrypted HTTPS / TCP 443"| PIP
    PIP -->|"3. Session endpoint"| Bastion
    Bastion -->|"4. RDP / TCP 3389 to private IP"| NSG
    NSG -->|"5. Allowed RDP traffic"| Guest
    Guest -->|"6. Desktop session"| SSMS
    SSMS -->|"7. Local SQL connection"| SQL
```

There are **two authentication boundaries**:

1. Microsoft Entra sign-in and Azure RBAC authorize access to Azure resources.
2. Windows credentials (or another explicitly configured supported VM sign-in
   method) authenticate to the guest. The SQL login is separate again.

Bastion removes the need to expose RDP/SSH on the target VM's public IP. It does
not eliminate the RDP service, guest firewall, NSG rules, or guest authentication.
It is not a VPN, application proxy, SQL 1433 proxy, or backup data path. In this
workshop you run SSMS **inside** the browser-hosted Windows desktop.

## Which SKU should participants use?

| Option | Suitable use | Important difference |
| --- | --- | --- |
| Developer | Low-cost lab where currently supported | Free shared service, limited features/concurrency; no dedicated AzureBastionSubnet/public IP |
| Basic | **Workshop default** for dedicated browser-based connectivity | Paid host; dedicated /26+ subnet and Standard static public IP |
| Standard | Native client/tunneling or other advanced requirements | Paid; not needed for this browser-based lab |
| Premium | Features such as session recording or private-only deployment | Paid advanced design; not the workshop default |

Check current region availability and feature limits in the
[Bastion documentation](https://learn.microsoft.com/azure/bastion/bastion-overview).
Do not assume Developer appears in the dedicated **Deploy Bastion** wizard.

## Connect to the portal lab

1. VM > **Connect > Bastion**.
2. Select dedicated **Basic** and deploy in the portal lab VNet/group.
3. If prompted for a subnet, create **exactly** `AzureBastionSubnet`,
   `10.10.2.0/26`. No workload NIC belongs in this subnet.
4. Create a Standard static Bastion public IP in the lab group.
5. After deployment, connect as `azureadmin` with the Windows password.
6. Expected: a Windows desktop in the browser while the VM NIC still has no public IP.

## Connect to the Terraform lab

- Keep the default `enable_bastion = true` and plan/apply.
  Terraform creates the host, public IP, and `10.20.2.0/26` Bastion subnet.
  Use the existing host from **VM > Connect > Bastion**.
- If you explicitly prefer Developer and it is available in your region,
  set `enable_bastion = false` and use the VM's Developer portal experience.
  That is an alternative, not the workshop default.
- Do not deploy a second dedicated Bastion manually in the same VNet or copy
  the portal lab's Bastion subnet CIDR into this VNet without checking addressing.

## Permissions and network controls

- For local-password connections, users need Reader on the target VM, its NIC,
  and Bastion resource; peering scenarios may need Reader on the target VNet.
  Creating Bastion requires resource write permissions. Contributor is used in
  this workshop; use least-privilege assignments for customer environments.
- Browser to Bastion endpoint needs HTTPS TCP 443 and working DNS. Corporate
  proxy/WebSocket restrictions can prevent sessions.
- Dedicated Bastion to this Windows VM needs TCP 3389 to the private address,
  allowed by effective subnet/NIC NSGs and Windows Firewall.
- This lab relies on default `AllowVnetInBound`, which is broad. A hardened VM
  rule should scope the RDP source to the Bastion subnet and be evaluated with
  other explicit allow/deny rules.
- The dedicated Bastion subnet has **no NSG in this sample**. If your organization
  requires one, apply the full
  [documented Bastion NSG rules](https://learn.microsoft.com/azure/bastion/bastion-nsg),
  including service/control-plane and internal communication rules. Allowing only
  inbound 443 is insufficient.
- The lab adds no NAT or other outbound gateway. Bastion carries the admin session,
  not guest internet traffic. Downloads, updates, extension provisioning and
  optional backups may need service access supplied by the existing environment.

## Cost and cleanup

Disconnecting a session or deallocating the SQL VM does not delete a dedicated
Bastion host. It and its public IP remain billable. Destroy Terraform-owned
Bastion through Terraform; delete portal-owned Bastion with the exact lab group.
Never delete a shared customer Bastion. See [cleanup](05-cleanup.md).
