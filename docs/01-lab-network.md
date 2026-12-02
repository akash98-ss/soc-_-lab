# 1. Home lab network 🏠

You need two or three virtual machines on your laptop that can talk to each other **and** reach the internet.

## The simple setup (recommended for beginners)

| VM | Role | Adapters |
|----|------|----------|
| `wazuh` | The SIEM (Ubuntu Server 24.04) | Adapter 1: **NAT** (internet). Adapter 2: **Host-only** (so your laptop can open the dashboard) |
| `kali` | Purple-team tester (Kali or any Linux) | Adapter 1: **NAT**. Adapter 2: **Host-only** |

Create the Host-only network in VirtualBox: **File > Tools > Network Manager > Host-only Networks > Create**.
Note the address range (for example `192.168.56.0/24`). Your VMs get addresses in that range.

```
 laptop ── host-only 192.168.56.0/24 ──┬── wazuh  (dashboard at https://192.168.56.x)
                                       └── kali
 both VMs ── NAT ── internet   (this is how WireGuard reaches AWS)
```

> 💡 The Wazuh VM only makes **outbound** connections to AWS. That is why you need **no router port forwarding**,
> even if your internet provider shares one public IP between many customers.

## Advanced: segmented lab with pfSense (optional)

If you already run a segmented lab (for example **attack**, **target** and **SOC** networks behind a pfSense virtual
router), put `wazuh` in the SOC network and `kali` in the attack network. Allow:

- SOC network → internet (outbound **UDP** to the AWS target for WireGuard)
- attack network → internet (so Kali can test the AWS web target)
- nothing inbound from the internet into any segment

The rest of this guide works the same way.

## Checklist ✅

- [ ] VirtualBox installed, Host-only network created
- [ ] VM `wazuh`: 4 vCPU, 8 GB RAM, 50 GB disk, two adapters
- [ ] VM `kali` created (can wait until step 7)
- [ ] Each VM can `ping 1.1.1.1`
