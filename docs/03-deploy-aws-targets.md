# 3. Deploy the vulnerable target on AWS ☁️

Here you create the "bait": a small server running **OWASP Juice Shop** (a deliberately vulnerable web shop used
for security training), protected by the safety measures from [step 0](00-safety-and-legal.md).

## What Terraform builds

- A private-by-default **VPC** with one public subnet
- A **security group** (firewall): web (80) open to the world, SSH (22) only from **your IP**, WireGuard (51820/udp)
- One **Ubuntu 24.04** EC2 instance (`t3.small` by default) with no IAM role, IMDSv2 only and an encrypted disk
- On first boot it installs Docker, starts Juice Shop behind nginx (JSON logs), generates WireGuard keys and
  installs the Wazuh agent (not started yet)

## 1. Prerequisites

1. An **AWS account**. Do not use the root user for daily work: create an **IAM user**, give it
   `AmazonEC2FullAccess` and `AmazonSSMReadOnlyAccess` (SSM is only used to look up the latest Ubuntu image),
   and create an access key. If you set `budget_email`, also allow `budgets:*`.
2. Install **Terraform** (or OpenTofu) and the **AWS CLI**, then run `aws configure` and paste the key.
3. Make an SSH key pair for this lab:

```bash
ssh-keygen -t ed25519 -f ~/.ssh/soc-lab
```

Windows PowerShell: `ssh-keygen -t ed25519 -f $env:USERPROFILE\.ssh\soc-lab`. Keep the private key **outside**
OneDrive/Dropbox and never commit it.

## 2. Configure

```bash
git clone https://github.com/<your-username>/hive-soc-lab.git
cd hive-soc-lab/terraform/aws-targets
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars`:

- `admin_cidr`: **your public IP with `/32`**. Find it with `curl https://checkip.amazonaws.com`
  (PowerShell: `(Invoke-WebRequest -UseBasicParsing https://checkip.amazonaws.com).Content`).
- `ssh_public_key`: paste the contents of `~/.ssh/soc-lab.pub` (the **.pub** file).
- `wazuh_version`: the version you installed in step 2 (for example `4.14`).
- `budget_email` (recommended): a monthly cost alert.

## 3. Deploy

```bash
terraform init
terraform plan      # read what will be created
terraform apply     # type "yes"
```

Terraform prints `web_public_ip`. **Wait about 5 minutes** for the first-boot setup to finish.

## 4. Check it

- Browse to `http://<web_public_ip>`: you should see the OWASP Juice Shop. 🧃
- Log in over SSH:

```bash
ssh -i ~/.ssh/soc-lab ubuntu@<web_public_ip>
sudo tail -n 5 /var/log/soc-lab-setup.log     # should end with SETUP COMPLETE
sudo cat /etc/wireguard/public.key            # you need this in step 4
sudo tail -n 3 /var/log/soc-web/access.json   # nginx JSON log lines
```

## 5. Lock down outbound traffic (after step 5 works)

When everything is installed and connected, block nearly all outbound traffic so a hijacked server cannot attack
anyone else. In `terraform.tfvars` add `lockdown_egress = true`, then `terraform apply`. WireGuard keeps working
because security groups automatically allow replies to connections your home lab opened.

> To update packages later, set it back to `false`, apply, update, then lock down again.

## 6. When your home IP changes

Timeouts on SSH almost always mean your IP changed. Update `admin_cidr` and run `terraform apply`. Only the firewall
rule changes.

## 💸 Cost and cleanup

A `t3.small` plus a public IPv4 address costs roughly $15-25 a month. To stop paying, run `terraform destroy`.
Because everything is code, you can bring it back in minutes.

## Checklist ✅

- [ ] Juice Shop loads in the browser
- [ ] SSH works from your IP only
- [ ] You saved the target's WireGuard public key
- [ ] Budget alert set
