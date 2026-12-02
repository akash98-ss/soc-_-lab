# Glossary 📖

| Term | Meaning |
|------|---------|
| **SOC** | Security Operations Center, the team that monitors and responds to attacks |
| **SIEM** | Security Information and Event Management: collects logs, detects threats, raises alerts |
| **XDR** | Extended detection and response: SIEM-like analysis plus endpoint protection |
| **Wazuh** | Free, open-source SIEM/XDR used in this lab |
| **Agent** | Small program on a server that reads logs and sends them to the SIEM |
| **Manager / server** | The Wazuh component that analyses incoming events with rules |
| **Indexer** | Stores alerts so you can search them |
| **Decoder** | Turns a raw log line into named fields (`srcip`, `uri`...) |
| **Rule** | A condition on those fields that produces an alert with a level (0-15) |
| **Alert level** | 0 = ignore, 3-6 = low, 7-11 = medium/high, 12-15 = critical |
| **MITRE ATT&CK** | Public catalogue of attacker techniques with IDs such as `T1190` |
| **T1190** | Exploit Public-Facing Application |
| **T1595** | Active Scanning (T1595.002 vulnerability scanning, T1595.003 wordlist scanning) |
| **T1110** | Brute Force |
| **IOC** | Indicator of Compromise: an IP, URL, hash or other sign of an attack |
| **False positive** | An alert caused by harmless activity |
| **Honeypot** | A fake system built to be attacked, in order to study attackers |
| **Purple team** | Attackers and defenders working together to improve detections |
| **WireGuard** | A simple, fast VPN protocol |
| **VPC** | Virtual Private Cloud: your own isolated network in AWS |
| **Security group** | AWS's stateful firewall for a server |
| **IMDSv2** | The safer version of the AWS instance metadata service |
| **Terraform** | Tool that creates cloud resources from code (Infrastructure as Code) |
| **Egress** | Outbound network traffic |
| **Defang** | Rewrite a URL (`hxxp://evil[.]com`) so nobody clicks it by accident |
