# 2. Install the Wazuh SIEM 🧰

**Wazuh** is a free, open-source SIEM and XDR platform. The "all-in-one" install puts the three parts on one VM:
the **server** (analyses logs), the **indexer** (stores alerts) and the **dashboard** (the web UI).

> Wazuh recommends **4 vCPU, 8 GiB RAM and 50 GB of storage** for this setup (up to 25 agents).
> Ubuntu 22.04 and 24.04 are supported.

## 1. Create the VM

In VirtualBox: Ubuntu Server **24.04 LTS**, 4 CPUs, 8192 MB RAM, 50 GB disk, adapters as in [step 1](01-lab-network.md).
During install enable **OpenSSH server**.

## 2. Update the system

```bash
sudo apt update && sudo apt -y upgrade
sudo apt install -y curl
```

## 3. Run the Wazuh installation assistant

```bash
curl -sO https://packages.wazuh.com/4.14/wazuh-install.sh && sudo bash ./wazuh-install.sh -a
```

This takes a while. When it finishes it prints the dashboard address and the **admin password**. **Copy the
password now.** To print all generated passwords again later:

```bash
sudo tar -O -xvf wazuh-install-files.tar wazuh-install-files/wazuh-passwords.txt
```

> 📌 `4.14` was the current version when this guide was written. Check the
> [Wazuh quickstart](https://documentation.wazuh.com/current/quickstart.html) for the latest version number and use
> that in the URL. **Remember your version**: agents must never be newer than the manager.

## 4. Open the dashboard

Find the VM's host-only IP with `ip -br a`, then browse to `https://<that-ip>` from your laptop.

- Your browser warns about the certificate. That is **expected** (it is self-signed). Continue anyway.
- Log in as `admin` with the password from step 3.

## 5. Check the services

```bash
sudo systemctl status wazuh-manager wazuh-indexer wazuh-dashboard --no-pager
```

All three should say `active (running)`.

## 6. Stop accidental upgrades, then snapshot

Wazuh recommends disabling its package repository after installing, so an `apt upgrade` can't break the setup:

```bash
sudo sed -i "s/^deb/#deb/" /etc/apt/sources.list.d/wazuh.list
sudo apt update
```

Then take a VirtualBox **snapshot** (Machine > Take Snapshot) called `wazuh-clean`. If you break something later,
you can roll back in seconds. 📸

## Checklist ✅

- [ ] Dashboard reachable and you can log in
- [ ] 3 services running
- [ ] Admin password saved in a password manager (not in Git!)
- [ ] Snapshot taken
- [ ] You wrote down the Wazuh version (for example `4.14`)
