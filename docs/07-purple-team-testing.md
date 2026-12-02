# 7. Purple-team testing 🟣

**Purple teaming** means the attackers ("red") and defenders ("blue") work together: you attack your own lab on
purpose to **prove that your detections fire**. A rule you never tested is a rule you cannot trust.

> ⚠️ Only run this against **your own** lab target. The script refuses to run without `--i-own-this-target`.

## 1. Run the simulation

From your Kali VM (or any Linux machine, or WSL):

```bash
./scripts/attack_simulation.sh --target http://<web_public_ip> --i-own-this-target
```

It sends harmless, attack-looking requests (SQL injection strings, XSS, path traversal, scanner user-agents,
probes for `/.env`, a burst of 404s and failed logins) and prints which rule you should expect for each one:

```
SQLi: quote OR 1=1                   HTTP 200  expect rule: 100110
scanner user-agent: sqlmap           HTTP 200  expect rule: 100113
...
```

> Your home IP must not be blocked by anything in front of the target. The target only rate-limits to protect the
> small server.

## 2. Check the alerts

In the Wazuh dashboard open **Threat Hunting** (Security events) and search:

```
rule.id: 1001*
```

You should see one alert for each line of the script output. Click an alert to see the full event, the MITRE tag
and the source IP.

## 3. Fill in the coverage matrix

Copy [`templates/detection-coverage-matrix.md`](../templates/detection-coverage-matrix.md) and mark for every test:
did the rule fire, how fast, and was the alert clear enough to act on? This table is one of the best things you can
show a recruiter. 📊

## 4. Try real tools (optional, own lab only)

Real scanners show how noisy attacks look in practice. Keep the scan gentle, since the target is a small server:

```bash
sqlmap -u "http://<web_public_ip>/rest/products/search?q=test" --batch --level=1 --risk=1
nikto -h http://<web_public_ip>
```

Expected: rule **100113** (scanner User-Agent) fires immediately, followed by injection and probe rules. Ask
yourself: *what did the scanner do that my rules missed?* Write the answer in the matrix.

## 5. When a rule does not fire

1. Is the request in `/var/log/soc-web/access.json` on the target? (If not: nginx or agent problem.)
2. Paste that line into `wazuh-logtest` on the manager. What rule matched instead?
3. Compare the logged URI with the rule's pattern. Is it encoded differently than you expected?
4. Fix the rule, re-run the offline tests (`python wazuh/tests/test_rules.py`) and add the missed payload as a new
   sample in `wazuh/tests/test_rules.py`.

That loop (test, miss, fix, retest) is detection engineering. 🔁

## Checklist ✅

- [ ] Every line of the script triggers the expected rule
- [ ] Coverage matrix filled in
- [ ] At least one miss found, fixed and re-tested
