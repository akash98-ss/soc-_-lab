# 🧭 Project blueprint: Hive SOC Lab

| | |
|---|---|
| **Version** | 1.0 (plan for release v1.0.0) |
| **Owner** | Akash Shinde ([@akash98-ss](https://github.com/akash98-ss)) |
| **Status** | v0.1 built, validation in progress |
| **Purpose** | Master plan: what we build, how, in what order, and how we know it is done |

---

## 1. Vision, goals and non-goals

**Vision.** A public, beginner-friendly reference that shows how to build a real SOC lab: a deliberately vulnerable
web app exposed to the internet, real attack traffic collected into a SIEM, detections written and **proven by
testing**, and findings written up as professional incident reports.

**Goals**

1. Anyone with a laptop and an AWS account can reproduce the lab from the guide alone.
2. Detections are **tested**, mapped to MITRE ATT&CK and measured (detection rate, time to alert).
3. The AWS side is **safe by design** (isolated, no credentials, locked-down outbound traffic, disposable).
4. The project produces **portfolio evidence**: working repo, real findings, incident reports, a coverage matrix.

**Non-goals** (deliberately out of scope)

- Offensive tooling, malware, C2 frameworks or anything meant to attack third parties
- A production-grade SOC (no HA clustering, no 24/7 on-call, no compliance claims)
- Hosting real data or real services in the lab

## 2. Audience

| Audience | What they get |
|----------|---------------|
| Beginners learning SOC/blue-team skills | A step-by-step guide with explanations and checklists |
| Students building a portfolio | A structure to copy, adapt and extend |
| Recruiters and interviewers | Evidence of hands-on SIEM, detection engineering, cloud and reporting skills |

## 3. Success criteria

| # | Criterion | Target | How measured |
|---|-----------|--------|--------------|
| S1 | Reproducible | A fresh user finishes steps 0-6 in under a day | One dry run by someone else |
| S2 | Detection rate | >= 90% of the 16 purple-team tests fire the expected rule | `templates/detection-coverage-matrix.md` |
| S3 | Time to alert | Median <= 60 s from request to alert | Matrix timing column |
| S4 | False positives | 0 alerts on the normal-traffic samples | `python wazuh/tests/test_rules.py` |
| S5 | Real findings | >= 3 incident reports from real internet traffic | `reports/` folder |
| S6 | Safe by design | No credentials on targets, egress locked down after setup | Checklist in step 0 + Terraform review |
| S7 | Quality gate | CI green on every push | GitHub Actions |
| S8 | Cost | <= 60 USD total for the time-boxed live exposure | AWS billing page |

## 4. System architecture

```mermaid
flowchart LR
  A[Internet bots and scanners] --> W
  A --> H
  subgraph AWS["AWS VPC (isolated)"]
    W["Web target<br/>Juice Shop + nginx JSON logs"]
    H["HiveWatch honeypot<br/>(phase 2)"]
  end
  W -- "agent, WireGuard" --> S
  H -- "agent, WireGuard" --> S
  subgraph HOME["Home lab (VirtualBox)"]
    S["Wazuh SIEM"]
    K["Kali purple-team"]
  end
  K -. "tests own lab" .-> W
```

### Components and design choices

| Component | Technology | Purpose | Why this choice |
|-----------|-----------|---------|-----------------|
| Bait | OWASP Juice Shop in Docker | Realistic vulnerable web app | Well known, safe to run, constantly probed by scanners |
| Reverse proxy | nginx | JSON access logs, rate limiting | Structured logs are far easier to detect on than text logs |
| SIEM | Wazuh 4.x all-in-one | Collect, decode, correlate, alert, dashboard | Free, widely used, strong learning value |
| Transport | WireGuard | Encrypted tunnel from AWS to the home SIEM | Home side connects **out**, so no router port forwarding |
| Infrastructure as code | Terraform / OpenTofu | Reproducible, disposable AWS target | Rebuild after compromise in minutes |
| Operating system | Ubuntu 24.04 LTS | Targets and SIEM VM | Supported by Wazuh, long support window |
| Attacker VM | Kali Linux | Purple-team testing | Standard toolset |
| Quality gate | GitHub Actions | Rule tests, lint, secret scan | Keeps the project trustworthy as it grows |

### Data flow for one attack

```mermaid
sequenceDiagram
  participant A as Attacker
  participant N as nginx and Juice Shop
  participant G as Wazuh agent
  participant M as Wazuh manager
  participant S as Analyst
  A->>N: HTTP request with SQLi payload
  N->>N: append JSON line to access.json
  G->>N: read the new log line
  G->>M: send event through WireGuard
  M->>M: decode JSON and match rules
  M->>S: alert rule 100110 level 10 T1190
  S->>S: triage, investigate, write report
```

## 5. Network and addressing plan

| Network | Range | Notes |
|---------|-------|-------|
| AWS VPC | `10.20.0.0/16` | One public subnet `10.20.1.0/24` |
| WireGuard tunnel | `10.66.0.0/24` | Manager `.1`, web target `.11`, honeypot `.12` |
| VirtualBox host-only | `192.168.56.0/24` (typical) | Laptop, Wazuh VM, Kali |

### Firewall matrix (AWS security group of the web target)

| Direction | Port | Source / destination | Purpose |
|-----------|------|----------------------|---------|
| In | 80/tcp | Internet | The bait |
| In | 22/tcp | **Your IP /32 only** | Admin SSH |
| In | 51820/udp | Internet | WireGuard (silent to anyone without the key) |
| Out (setup) | all | Internet | Package installation |
| Out (lockdown) | 123/udp | Internet | Time sync only |

Agent traffic uses ports 1514/1515 **inside** the tunnel to `10.66.0.1`; nothing is exposed at home.

## 6. Security design and threat model

| Threat | Impact | Control | Residual risk |
|--------|--------|---------|---------------|
| Web target compromised | Used to attack others, or to pivot | Isolated VPC, outbound lockdown, no IAM role, IMDSv2 hop limit 1, container capability drop | Low |
| AWS account abuse flag or suspension | Lab lost | Outbound lockdown, read provider policy, monitor account email | Low |
| Credential or key leak in Git | Server takeover | `.gitignore`, CI secret scan, SSH only from your IP | Low |
| Runaway cost | Bill shock | Budget alert, time-boxed exposure, `terraform destroy` | Low-medium |
| Admin lockout (IP change) | Lost access | `admin_cidr` variable, key kept in two places | Low |
| Wazuh VM compromised via tunnel | Home network exposure | Tunnel only allows `10.66.0.1/32`, VM on isolated host-only network | Low |
| Publishing sensitive data | Privacy or security harm | Mask IPs, defang URLs, never publish visitor-typed passwords | Low |
| Legal exposure from testing | Legal trouble | Only test your own lab (`--i-own-this-target`) | Low |

**Principles:** least privilege, assume breach, everything disposable, secrets never in Git, and publish only
masked data.

## 7. Logging and data design

| Source | Format | Collected by | Status |
|--------|--------|--------------|--------|
| nginx access log | JSON, one line per request | Wazuh agent `localfile` (`json`) | ✅ built |
| Target OS auth log (SSH) | syslog | Wazuh built-in decoders | ✅ built-in |
| Docker / Juice Shop events | container logs | Wazuh agent | 🔲 planned |
| HiveWatch honeypot | SQLite to JSON lines | Small exporter + agent | 🔲 phase 2 |
| Windows endpoint | Sysmon / Security events | Wazuh agent | 🔲 phase 3 |

**Log schema (nginx):** `time, srcip, request_method, uri, status, bytes, request_time, http_referer,
http_user_agent, host`. The field name `srcip` is deliberate: Wazuh recognises it as a source IP.

**Retention:** keep Wazuh alerts for the experiment window plus the writing period (about 90 days). Rotate the
nginx logs weekly (already configured). **Privacy:** logs contain visitor IPs and possibly mistyped credentials,
so raw logs stay private and only masked aggregates are published.

## 8. Detection engineering design

**Rule ID scheme:** `100100-100199` web rules, `100200-100299` SSH/honeypot, `100300-100399` Windows, `100900+` tests.

**Severity policy**

| Level | Meaning | Example |
|-------|---------|---------|
| 0 | Building block, never alerts | Base rule, single 404 |
| 8 | Reconnaissance, low urgency | Scanner User-Agent, `.env` probe |
| 10 | Active attack attempt | SQLi, XSS, directory brute force |
| 12 | High-risk technique | Command injection, JNDI lookup |

### ATT&CK coverage map

| Tactic | Technique | Rule(s) | Status |
|--------|-----------|---------|--------|
| Initial Access | T1190 Exploit Public-Facing Application | 100110, 100111, 100112, 100115, 100116 | ✅ |
| Reconnaissance | T1595.002 Vulnerability Scanning | 100113, 100114 | ✅ |
| Reconnaissance | T1595.003 Wordlist Scanning | 100121 | ✅ (verify live) |
| Credential Access | T1110 Brute Force (web login) | 100126 | ✅ (verify live) |
| Credential Access | T1110.001 Password Guessing (SSH) | Wazuh built-in, HiveWatch | 🔲 phase 2 |
| Execution / Persistence | Post-exploitation on Windows | Sysmon rules | 🔲 phase 3 |

### Detection lifecycle (every rule follows it)

1. **Idea** from a real log line or a technique in ATT&CK
2. **Write** the rule with a MITRE tag and a clear description
3. **Offline test**: add attack and benign samples to `wazuh/tests/test_rules.py`
4. **`wazuh-logtest`** in a real Wazuh
5. **Purple-team test** with `attack_simulation.sh` or a real tool
6. **Deploy**, then **tune** against real traffic (false positives)
7. **Record** the result in the coverage matrix

**Quality gates:** no rule merges without a passing attack sample **and** a benign sample, and CI must be green.

## 9. SOC operations

**Workflow:** Detect, Triage, Investigate, Respond, Report, Improve (feed lessons back into rules).

| Severity | Typical alert | Action |
|----------|---------------|--------|
| Low | Scanner User-Agent | Log and batch-review weekly |
| Medium | Injection attempt that returned 4xx | Review daily, note source |
| High | Injection that returned 200 with a large response | Investigate now, write an incident report |

**Runbooks to write** (`docs/runbooks/`): web attack triage, brute-force triage, scanner sweep, "is this me testing?",
and "lab server looks compromised: destroy and rebuild".

**Weekly cadence:** review top alerts, tune two rules, publish one finding, check cost and disk.

## 10. Delivery plan

```mermaid
gantt
  title Delivery plan (8 weeks)
  dateFormat YYYY-MM-DD
  axisFormat %d %b
  section Foundation
  Wazuh VM and home network        :a1, 2026-12-01, 7d
  AWS target with Terraform        :a2, after a1, 7d
  section Pipeline
  WireGuard and agents             :b1, after a2, 7d
  Detection rules                  :b2, after b1, 7d
  section Validation
  Purple-team testing and matrix   :c1, after b2, 7d
  Live exposure and tuning         :c2, after c1, 14d
  section Publishing
  Incident reports and v1.0        :d1, after c2, 7d
```

| Phase | Weeks | Deliverables | Exit criteria (acceptance test) |
|-------|-------|--------------|---------------------------------|
| P1 Foundation | 1 | Wazuh VM running, snapshot, network documented | Dashboard login works, three services active |
| P2 Target | 2 | Terraform applied, Juice Shop reachable, JSON logs | Browser loads the site, `access.json` grows |
| P3 Pipeline | 3 | WireGuard tunnel, agent active | Handshake recent, agent **Active**, events in `archives.json` |
| P4 Detection | 4 | Rules installed and logtested | `wazuh-logtest` returns the expected rule for every sample |
| P5 Validation | 5 | Coverage matrix with real results, gaps fixed | S2 and S3 met |
| P6 Live exposure | 6-7 | Egress locked down, real traffic collected | At least 7 days of clean data, rules tuned |
| P7 Publish | 8 | 3 incident reports, v1.0.0 release, screenshots, blog/LinkedIn post | S1 to S8 reviewed |

**Dependencies:** AWS account in good standing, Wazuh version compatible with the agent, a laptop with 16 GB RAM.

## 11. Repository and documentation standards

- **Structure:** see the README. `reports/` (published, masked) and `docs/runbooks/` are added during P5-P7.
- **README rules:** state what it is, show the architecture, list prerequisites and cost, include an honest
  verified/not-verified table, and add screenshots of the dashboard, agents and alerts.
- **Branching:** work on short-lived branches, merge to `main` through pull requests (even when you are the only
  contributor, because it builds the habit and the history).
- **Commits:** small, with clear messages (`rules: add JNDI detection and tests`).
- **CI (`.github/workflows/ci.yml`):** rule tests, XML validity, shellcheck, compose parse, `tofu fmt`, secret scan.
- **Releases:** `v0.1.0` (built), `v0.5.0` (validated end to end), `v1.0.0` (real findings published).
- **Community files:** `CONTRIBUTING.md`, issue templates (bug, doc fix, new detection), `SECURITY.md`.
- **Screenshot checklist:** Wazuh agents page, an alert detail, the coverage matrix, the architecture diagram.

## 12. Cost model and guardrails

| Item | Approx. monthly (USD) |
|------|----------------------:|
| EC2 `t3.small` (web target) | ~19 |
| Public IPv4 address | ~3.7 |
| 20 GB gp3 disk | ~2 |
| Data transfer | ~0 (small) |
| Wazuh, Kali, VirtualBox | 0 |
| **Web target total** | **~25** |
| Existing honeypot instance (if kept running) | ~13 |

> These are estimates from public pricing. Check the AWS pricing page and your Billing console.

**Guardrails:** monthly budget alert (`budget_email`), **time-box the live exposure** to 4-8 weeks, and run
`terraform destroy` when finished. With about 6 months of new-account credits, running **both** instances for the
whole period would use most of them, so plan the exposure window instead of leaving it on.

## 13. Risk register

| # | Risk | Likelihood | Impact | Mitigation |
|---|------|:----------:|:------:|------------|
| R1 | Cost overrun | Medium | Medium | Budget alert, destroy when idle |
| R2 | Wazuh does not decode the JSON field as expected | Medium | Medium | `wazuh-logtest` early (P4), fallback documented |
| R3 | Frequency rules never fire | Medium | Low | Documented fallback (`same_field`), tested in P5 |
| R4 | Few real attacks arrive | Medium | Medium | Add the honeypot, keep the lab up longer, use purple-team data as backup |
| R5 | Agent newer than manager | Low | High | `wazuh_version` variable, pin versions |
| R6 | Admin locked out by an IP change | High | Low | `admin_cidr` workflow, second copy of the key |
| R7 | Laptop RAM too small for the Wazuh VM | Medium | Medium | Close other apps, or run Wazuh on a small cloud VM |
| R8 | Sensitive data published | Low | High | Masking defaults, checklist, review before every release |
| R9 | AWS account issue | Low | High | Lockdown egress, follow policy, keep Terraform to rebuild elsewhere |

## 14. Metrics to report in the write-up

Detection rate and median time to alert (matrix), alerts per rule, top sources (masked), false positives found and
fixed, number of real incidents analysed, uptime and total cost. These numbers turn the project from "I built a
lab" into "I measured a lab".

## 15. Roadmap after v1.0

- [ ] HiveWatch honeypot logs into Wazuh (rules `100200+`)
- [ ] Windows endpoint with Sysmon (rules `100300+`)
- [ ] Active response: temporary IP block for abusive sources
- [ ] Threat-intel enrichment (AbuseIPDB, VirusTotal)
- [ ] Sigma rule import
- [ ] Alert notifications to Discord or Telegram
- [ ] Terraform module for the honeypot instance

## 16. Portfolio outputs

- **Resume bullets** (use only real numbers): *Built and operated an internet-facing SOC lab (AWS, Terraform,
  Wazuh); wrote N ATT&CK-mapped detection rules with offline and purple-team tests; achieved X% detection rate
  with a median time to alert of Y s; published Z incident reports from real traffic.*
- **Content plan:** a LinkedIn post at v0.5 (the architecture), one at v1.0 (the findings), and one blog post on
  "what 4 weeks of real attacks looked like".
- **Interview stories:** a rule that missed a payload and how you fixed it; a false positive you tuned; the safety
  design and why outbound lockdown matters.

## 17. Definition of Done (v1.0.0)

- [ ] A second person reproduced steps 0-6 from the docs
- [ ] CI green, no secrets in the history
- [ ] Coverage matrix filled with real results (>= 90% detected)
- [ ] Egress lockdown verified
- [ ] >= 7 days of real traffic analysed, rules tuned
- [ ] 3 incident reports published (masked)
- [ ] README has screenshots and an up-to-date verified/not-verified table
- [ ] Release `v1.0.0` tagged and announced

## Appendix: key decisions

| Decision | Chosen | Alternatives | Reason |
|----------|--------|--------------|--------|
| SIEM | Wazuh | Elastic Security, Security Onion, Splunk Free | Free, common in job posts, all-in-one install |
| SIEM location | Home VM | AWS instance | Wazuh wants 8 GB RAM; avoids cloud cost |
| Transport | WireGuard | SSH tunnels, public manager port | Simple, fast, nothing exposed at home |
| Bait | Juice Shop | DVWA, custom app | Modern, rich vulnerabilities, scanners probe it |
| Provisioning | Terraform | Console clicking | Repeatable, reviewable, disposable |
| Instance OS | Ubuntu 24.04 LTS | Amazon Linux | Wazuh support, familiar tooling |
| Rule engine tests | Offline Python harness | Manual only | Catches regressions in CI without a Wazuh server |
