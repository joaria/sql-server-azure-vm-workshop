# Appendix C - Troubleshooting

[Workshop home](../README.md)

Read the exact Azure operation or extension error first. Do not repeatedly apply
blindly, remove state, expose SQL publicly, or disable organization controls.

| Symptom | Check / action |
| --- | --- |
| Quota exceeded | Regional and VM-family available vCPUs; request quota or use an approved supported size |
| `SkuNotAvailable` | Region/zone restrictions and image/Trusted Launch compatibility; quota alone does not guarantee capacity |
| `MissingSubscriptionRegistration` | Register the named provider with an authorized account; wait for `Registered` |
| Subscription cannot be determined | Set local `subscription_id`, run `az login`, select the intended subscription |
| `AuthorizationFailed` | Check scope, tenant, policy, and role propagation; ask the administrator for the required permission |
| Password rejected | Meet current Windows/SQL complexity requirements; do not include passwords in logs |
| Extension/storage provisioning fails | VM must be running; verify attached LUNs, extension error, DNS and required service connectivity. No outbound gateway is provisioned by this lab |
| Updates/discovery fail on private VM | Check approved existing access to required service endpoints and effective NSG/firewall rules; skip optional connected exercises if access is unavailable |
| Bastion not offered | Basic is the workshop default; check deployment status, supported region and permissions. Developer is an optional alternative, not a public RDP rule |
| Bastion session fails | HTTPS/WebSocket path, RBAC, private 3389 NSGs, guest firewall/RDP service and Windows credentials |
| SQL login fails through desktop | Windows login and SQL login are separate; test Windows authentication to `localhost` first |
| Certificate trust failure | Use a trusted certificate in production; lab-only trust-server-certificate is described in Lab 1 |
| tempdb missing after host move | Confirm a size with local temporary disk and SQL IaaS extension health; never keep user data on D: |
| Managed disk grew but F: did not | Azure disk capacity and guest pool/volume sizes are different; use a supported storage growth procedure |
| Assessment cannot enable | Create/select an existing permitted workspace first; verify roles and agent provisioning |
| State lock failure | Identify the active operation/owner; only unlock after proving no writer is active; never delete state |
| Destroy fails | Check unmanaged resources, locks, backup containers and retention. Resolve only your lab resources |
| SQL backup discovery fails | Correct region/vault, running SQL/VM, workload extension, documented service-account SQL permissions and egress |
| No PITR range or missing marker 2 | FULL recovery, successful full plus continuous successful logs, target timestamp/time zone, competing jobs |
| Restore file conflict | Use a new database name **and** new physical paths; do not overwrite source files |
| Vault will not delete | Active/soft-deleted items, registered containers, immutability and retention; follow approved lifecycle |

For support, capture resource names, operation time/ID and a **redacted** error.
Do not attach state, plans, credentials, subscription configuration, private
customer data, or session recordings without explicit approval.
