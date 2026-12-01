# 4. Connect AWS to your lab with WireGuard 🔐

**WireGuard** is a small, fast VPN. It creates an encrypted tunnel so the Wazuh agent on AWS can send logs to the
Wazuh server in your VirtualBox lab **without opening any port on your home router**.

## How it works

```
 Wazuh VM (home)  10.66.0.1   ──── connects OUT ────►   AWS target  10.66.0.11
 listens for agents (1514/1515)                          Wazuh agent sends logs to 10.66.0.1
```

- Every machine has a **private key** (stays on that machine) and a **public key** (you share it).
- Your **home VM connects out** to AWS and sends a keepalive every 25 seconds, which keeps the path open.
- The tunnel network is `10.66.0.0/24`: manager `10.66.0.1`, web target `10.66.0.11`.

## 1. On the Wazuh VM: install WireGuard and make keys

```bash
sudo apt install -y wireguard
sudo sh -c 'umask 077; wg genkey | tee /etc/wireguard/manager.key | wg pubkey > /etc/wireguard/manager.pub'
sudo cat /etc/wireguard/manager.pub     # <- the manager PUBLIC key, you will paste it on AWS
```

## 2. On the AWS target: finish the setup

SSH into the target and paste the **manager public key**:

```bash
sudo /opt/soc/target-finish-setup.sh <MANAGER_PUBLIC_KEY>
```

The script writes the WireGuard config, points the Wazuh agent at `10.66.0.1`, tells it to read the nginx JSON
log, and starts both. At the end it prints the **target's public key**. Copy it.

## 3. On the Wazuh VM: write the tunnel config

```bash
sudo nano /etc/wireguard/wg0.conf
```

Use [`wireguard/manager-wg0.conf.example`](../wireguard/manager-wg0.conf.example) as a template:

- `PrivateKey`: the output of `sudo cat /etc/wireguard/manager.key`
- `PublicKey`: the **target's** public key from step 2
- `Endpoint`: `<web_public_ip>:51820`

Then lock the file down: `sudo chmod 600 /etc/wireguard/wg0.conf`

## 4. Start the tunnel

```bash
sudo systemctl enable --now wg-quick@wg0
sudo wg show
```

Look for **`latest handshake: a few seconds ago`** under the peer. Then test:

```bash
ping -c 3 10.66.0.11
```

## Troubleshooting 🔧

| Symptom | Likely cause |
|---------|--------------|
| No `latest handshake` | AWS security group lacks **UDP 51820**, wrong `Endpoint` IP, or public/private keys mixed up |
| Handshake works, ping fails | `AllowedIPs` wrong (must be `10.66.0.11/32` on the manager) |
| Works, then stops after some minutes | Missing `PersistentKeepalive = 25` on the manager |
| `wg-quick` error about the key | A stray space or a missing `=` at the end of the key |

Never commit `wg0.conf`, `*.key` or private keys. The `.gitignore` in this repo already blocks them.

## Checklist ✅

- [ ] `sudo wg show` shows a recent handshake
- [ ] `ping 10.66.0.11` works from the Wazuh VM
