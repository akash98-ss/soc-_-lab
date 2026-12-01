# 🛡️ Hive SOC Lab

> **Build your own SOC lab, step by step.** Expose a deliberately vulnerable web app on AWS, collect the real
> attacks it attracts, and learn SIEM, detection engineering and incident response with **Wazuh**. 🐝
> Written for beginners. Every command is explained.

![wazuh](https://img.shields.io/badge/SIEM-Wazuh-005571)
![terraform](https://img.shields.io/badge/IaC-Terraform-7B42BC?logo=terraform&logoColor=white)
![aws](https://img.shields.io/badge/cloud-AWS-232F3E?logo=amazonwebservices&logoColor=white)
![status](https://img.shields.io/badge/status-v0.1%20learning%20project-orange)
![license](https://img.shields.io/badge/license-MIT-green)
[![CI](https://github.com/akash98-ss/hive-soc-lab/actions/workflows/ci.yml/badge.svg)](https://github.com/akash98-ss/hive-soc-lab/actions)

---

## 🤔 What is a SOC lab?

A **SOC** (Security Operations Center) is the team that watches for attacks. A **SIEM** is its main tool: it
collects logs from many machines, raises alerts, and lets analysts investigate. This project gives you a
safe, cheap place to **practise that job with real traffic** instead of only reading about it. 🎓

## 🏗️ Architecture

```mermaid
flowchart LR
  A[Internet bots and scanners] --> W
  A --> H
  subgraph AWS["AWS VPC (isolated)"]
    W["Vulnerable web app<br/>Juice Shop + nginx JSON logs"]
    H["HiveWatch SSH honeypot<br/>(optional)"]
  end
  W -- "Wazuh agent over WireGuard" --> S
  H -- "Wazuh agent over WireGuard" --> S
  subgraph HOME["Home lab (VirtualBox)"]
    S["Wazuh SIEM<br/>manager + indexer + dashboard"]
    K["Kali: purple-team tests"]
  end
  K -. "tests your own lab" .-> W
```

- 🌍 **AWS** hosts the bait (so real attackers can find it).
- 🏠 **Your laptop** runs the SIEM (free, and Wazuh needs more RAM than a cheap cloud server has).
- 🔐 A **WireGuard tunnel** carries the logs. Your home router needs **no open ports**.

## 🎯 What you will learn

- Deploying cloud infrastructure with **Terraform** (and locking it down safely) ☁️
- Installing and using a real **SIEM** (Wazuh) 🧰
- Writing **custom detection rules** and mapping them to **MITRE ATT&CK** 🧠
- **Purple teaming**: attack your own lab and prove your detections fire 🟣
- Triage and **incident report writing** 📝

## 🧾 What you need

| Item | Details |
|------|---------|
| Laptop/PC | **16 GB RAM** recommended. The Wazuh VM wants 4 vCPU, 8 GB RAM, 50 GB disk |
| Software | VirtualBox, Git, Terraform (or OpenTofu), AWS CLI |
| AWS account | A new account's free credits are enough. Expect roughly **$15-25 per month** while the lab is running |
| Time | About a weekend for the basic lab, 6-8 weeks to do everything properly |

## 🗺️ The guide

| Step | Guide | Time |
|------|-------|------|
| 0 | [Safety and legal basics (read first!)](docs/00-safety-and-legal.md) | 10 min |
| 1 | [Home lab network](docs/01-lab-network.md) | 20 min |
| 2 | [Install the Wazuh SIEM](docs/02-install-wazuh.md) | 45 min |
| 3 | [Deploy the vulnerable target on AWS](docs/03-deploy-aws-targets.md) | 40 min |
| 4 | [Connect AWS to your lab with WireGuard](docs/04-wireguard-tunnel.md) | 30 min |
| 5 | [Connect the agent and check the logs](docs/05-connect-agents-and-logs.md) | 20 min |
| 6 | [Install the detection rules](docs/06-detection-rules.md) | 30 min |
| 7 | [Purple-team testing](docs/07-purple-team-testing.md) | 1 hour |
| 8 | [Write incident reports](docs/08-incident-reports.md) | ongoing |
| 🧭 | [**Project blueprint**: goals, architecture, plan, risks, KPIs](docs/BLUEPRINT.md) | |
| 📖 | [Glossary](docs/glossary.md) and [Troubleshooting](docs/troubleshooting.md) | |

## 📁 Repo layout

```
terraform/aws-targets/   AWS VPC, firewall, locked-down web server (Terraform)
targets/web/             Juice Shop + nginx (JSON access logs)
wazuh/rules/             custom detection rules (MITRE ATT&CK mapped)
wazuh/tests/             offline tests for the rules + sample logs
wazuh/agent/             agent log-collection snippet
wireguard/               example tunnel configs
scripts/                 target setup helper + attack simulation
templates/               incident report + detection coverage matrix
docs/                    the step-by-step guide
```

## 🚨 Detections included

| Rule | What it catches | ATT&CK |
|------|-----------------|--------|
| 100110 | SQL injection attempts | T1190 |
| 100111 | Cross-site scripting (XSS) | T1190 |
| 100112 | Path traversal / local file inclusion | T1190 |
| 100115 | OS command injection | T1190 |
| 100116 | Log4Shell-style JNDI strings | T1190 |
| 100113 | Scanner tools (sqlmap, nikto, nmap...) in User-Agent | T1595.002 |
| 100114 | Probes for `.env`, `.git`, admin panels | T1595.002 |
| 100121 | Burst of 404s (directory brute force) | T1595.003 |
| 100126 | Burst of failed web logins | T1110 |

## ✅ What has been tested (honest status)

This is **v0.1**. Here is exactly what was verified and what was not:

| Verified ✅ | Not yet verified in a live environment ⚠️ |
|-------------|-------------------------------------------|
| Rules are valid XML, structure checks pass | Rules loaded inside a real Wazuh manager (use `wazuh-logtest`, see [step 6](docs/06-detection-rules.md)) |
| 29 offline tests: attacks trigger the right rule, normal traffic triggers none | Frequency rules (100121, 100126) on live traffic |
| `attack_simulation.sh` against a mock server triggers every rule | Wazuh and WireGuard steps (they follow the official docs but were not run end to end here) |
| Terraform files parse (`tofu fmt`), template variables match | `terraform apply` against a real AWS account |
| Shell scripts pass `bash -n`, compose file parses | |

If something breaks for you, please **open an issue**. Real-world bug reports are how this guide gets better. 🐛

## 🛡️ Safety

This project deliberately exposes a vulnerable app to the internet. **Read [step 0](docs/00-safety-and-legal.md)
before you deploy anything.** Only test systems you own.

## 🗺️ Roadmap

- [x] Isolated AWS target + JSON logging + Wazuh rules + purple-team script
- [ ] Ship [HiveWatch](https://github.com/akash98-ss/HiveWatch) honeypot logs into Wazuh
- [ ] Windows endpoint + Sysmon logs
- [ ] Wazuh active response (auto-block abusive IPs)
- [ ] Sigma rule conversion
- [ ] Threat-intel enrichment (AbuseIPDB / VirusTotal)
- [ ] Published incident reports from real internet traffic

## 📄 License

MIT
