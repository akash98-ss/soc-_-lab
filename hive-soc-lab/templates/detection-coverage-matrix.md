# Detection coverage matrix

Fill in after running `scripts/attack_simulation.sh`. Date of test: YYYY-MM-DD. Wazuh version: x.y.

| # | Test | ATT&CK | Expected rule | Fired? | Alert clear enough to act on? | Notes / fix |
|---|------|--------|---------------|:------:|:----------------------------:|-------------|
| 1 | SQLi: quote OR 1=1 | T1190 | 100110 | ☐ | ☐ | |
| 2 | SQLi: UNION SELECT | T1190 | 100110 | ☐ | ☐ | |
| 3 | SQLi: time-based sleep() | T1190 | 100110 | ☐ | ☐ | |
| 4 | XSS: script tag | T1190 | 100111 | ☐ | ☐ | |
| 5 | XSS: onerror handler | T1190 | 100111 | ☐ | ☐ | |
| 6 | Path traversal: /etc/passwd | T1190 | 100112 | ☐ | ☐ | |
| 7 | Command injection: ;cat | T1190 | 100115 | ☐ | ☐ | |
| 8 | Log4Shell-style JNDI | T1190 | 100116 | ☐ | ☐ | |
| 9 | Scanner UA: sqlmap | T1595.002 | 100113 | ☐ | ☐ | |
| 10 | Scanner UA: nikto | T1595.002 | 100113 | ☐ | ☐ | |
| 11 | Sensitive file: /.env | T1595.002 | 100114 | ☐ | ☐ | |
| 12 | Sensitive file: /.git/config | T1595.002 | 100114 | ☐ | ☐ | |
| 13 | Admin probe: /wp-login.php | T1595.002 | 100114 | ☐ | ☐ | |
| 14 | Admin probe: /phpmyadmin/ | T1595.002 | 100114 | ☐ | ☐ | |
| 15 | 404 burst (20 in 2s) | T1595.003 | 100121 | ☐ | ☐ | |
| 16 | Failed login burst (12) | T1110 | 100126 | ☐ | ☐ | |

## Gaps found
| Gap | Fix | Re-tested? |
|-----|-----|:----------:|
| | | ☐ |

## Summary
- Tests: 16, detected: __ / 16, detection rate: __%
- Average time from request to alert: __ s
