# 8. Write incident reports 📝

Analysts are judged by how clearly they explain what happened. After the lab has been exposed for a few weeks,
pick **real events** from your dashboard and write them up.

## What makes a good report

1. **Summary** in 2-3 sentences that a manager could read
2. **Timeline** with exact times (use UTC)
3. **Evidence**: the alerts, rule IDs and log lines (with IPs masked)
4. **Analysis**: what did the attacker try, did it work, how do you know?
5. **MITRE ATT&CK mapping**
6. **Impact**: what was exposed (in this lab: nothing real, say so)
7. **Recommendations**: what would stop this in a real company

Use [`templates/incident-report-template.md`](../templates/incident-report-template.md).

## Good events to write about

- A scanner sweep that hit many paths in a few seconds (rules 100113, 100114, 100121)
- A SQL injection or XSS attempt (100110, 100111)
- A burst of failed logins against the web app (100126)
- Repeated SSH password guessing against the target (Wazuh's built-in sshd rules)

## Triage questions to ask for every alert

- Is this **real** or a false positive? (Was it me testing?)
- Did the request **succeed**? Look at the HTTP status and response size.
- Is the source IP **new** or has it been seen before?
- Does the same source appear in **other** alerts?
- What would I do next in a real company? (block, escalate, ignore, tune the rule)

## Publish safely

Before you share a report, remove or mask: real IPs (`1.2.x.x`), your server's IP, passwords typed by visitors,
account IDs and keys. Defang URLs (`hxxp://evil[.]com`). See [step 0](00-safety-and-legal.md).
