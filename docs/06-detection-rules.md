# 6. Install the detection rules 🧠

**Detection engineering** means writing rules that turn raw logs into useful alerts. This repo ships
[`wazuh/rules/local_rules.xml`](../wazuh/rules/local_rules.xml) for the nginx JSON log.

## What the rules do

| Rule | Level | Detects | ATT&CK |
|------|:-----:|---------|--------|
| 100100 | 0 | Base rule: any nginx JSON event (never alerts) | |
| 100110 | 10 | SQL injection | T1190 |
| 100111 | 10 | XSS | T1190 |
| 100112 | 10 | Path traversal / LFI | T1190 |
| 100115 | 12 | Command injection | T1190 |
| 100116 | 12 | Log4Shell-style JNDI | T1190 |
| 100113 | 8 | Scanner User-Agent (sqlmap, nikto...) | T1595.002 |
| 100114 | 8 | Sensitive-file and admin-panel probes | T1595.002 |
| 100121 | 10 | 15+ HTTP 404s in 30s from one IP | T1595.003 |
| 100126 | 10 | 8+ failed logins in 60s from one IP | T1110 |

> nginx logs the **raw** URL, so attackers' payloads usually arrive URL-encoded (`%27` = `'`, `%20` = space).
> Every pattern matches both the plain and the encoded form.

## 1. Test the rules offline first (no Wazuh needed)

On your laptop, in the repo folder:

```bash
python wazuh/tests/test_rules.py
```

You should see `ALL TESTS PASSED`. The test checks that each attack sample triggers the intended rule and that
normal traffic (searching for "orange juice", an apostrophe in a word, and so on) triggers **nothing**.

## 2. Install the rules on the Wazuh VM

```bash
sudo nano /var/ossec/etc/rules/local_rules.xml
```

Paste the whole `<group name="soc_lab,web,nginx,"> ... </group>` block from `wazuh/rules/local_rules.xml` at the
end of the file (**append**, do not delete rules that are already there). Then check the configuration:

```bash
sudo /var/ossec/bin/wazuh-analysisd -t       # no output = config OK
```

## 3. Test with wazuh-logtest (important!)

`wazuh-logtest` shows exactly how Wazuh would process one log line. Run it:

```bash
sudo /var/ossec/bin/wazuh-logtest
```

Paste this single line (a SQL injection attempt) and press Enter:

```
{"time":"2026-11-30T10:00:00+00:00","srcip":"198.51.100.7","request_method":"GET","uri":"/rest/products/search?q=%27%20OR%201%3D1--","status":200,"bytes":512,"request_time":0.004,"http_referer":"","http_user_agent":"Mozilla/5.0","host":"lab.example"}
```

At the end you should see **`Rule id: '100110'`**, `Level: '10'` and `mitre.id: ['T1190']`. More ready-made lines are in
`wazuh/tests/sample-logs/web-attacks.log` (one JSON event per line).

If a line does not trigger the rule you expect, the output shows which decoder and rule matched instead. That is
the fastest way to debug a rule. 🔍

## 4. Activate

```bash
sudo systemctl restart wazuh-manager
```

## Known things to verify in your environment ⚠️

- **Source IP in alerts:** the nginx log names the client field `srcip`, which Wazuh recognises. If alerts show
  an empty source IP, check how your Wazuh version decodes JSON with `wazuh-logtest`.
- **Frequency rules** (100121, 100126) use `<same_source_ip />`. If they never fire during the purple-team test,
  replace that line with `<same_field>srcip</same_field>` and test again.
- **Tuning:** if a rule is noisy for your traffic, lower its `level`, or add a `<field>` condition to exclude your
  own IP. Writing and adjusting rules is the real SOC skill.

## Checklist ✅

- [ ] Offline tests pass
- [ ] `wazuh-analysisd -t` is clean
- [ ] `wazuh-logtest` reports `100110` for the sample line
- [ ] Manager restarted
