# Incident report: <short title>

| Field | Value |
|-------|-------|
| Report ID | IR-YYYY-NNN |
| Analyst | <your name> |
| Date written | YYYY-MM-DD |
| Severity | Low / Medium / High / Critical |
| Status | Open / Closed |
| Real or lab traffic | Real internet traffic against a lab target |

## 1. Summary
<2-3 sentences. What happened, was it successful, what do you recommend?>

## 2. Detection
- Alert(s): rule IDs and descriptions
- First seen: YYYY-MM-DD HH:MM UTC
- Source: <masked IP, e.g. 203.0.x.x>, <GeoIP country, with the caveat that it is where the IP is registered>

## 3. Timeline (UTC)
| Time | Event | Evidence |
|------|-------|----------|
| 10:01:12 | First scanner request | rule 100113 |
| 10:01:14 | Probe for `/.env` | rule 100114 |

## 4. Analysis
- What did the attacker try?
- Did it succeed? (HTTP status, response size, follow-up requests)
- Is this part of a wider scan? Other alerts from the same source?
- False positive? Why not?

## 5. MITRE ATT&CK mapping
| Tactic | Technique | Evidence |
|--------|-----------|----------|
| Reconnaissance | T1595.002 Vulnerability Scanning | sqlmap User-Agent |

## 6. Impact
<What was exposed? In this lab: nothing real. State it explicitly.>

## 7. Indicators of compromise (defanged)
- IP: `203.0.x.x`
- User-Agent: `...`
- URLs: `hxxp://example[.]com/...`

## 8. Response and recommendations
- Immediate action (block, monitor, ignore)
- Detection tuning (what to change in the rules)
- Prevention (what would stop this in a real environment)

## 9. Lessons learned
<What did this teach you about the attack or about your detections?>
