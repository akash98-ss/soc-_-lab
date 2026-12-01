#!/usr/bin/env python3
"""
Offline test for wazuh/rules/local_rules.xml (no Wazuh needed).

It loads every rule, applies each rule's pcre2 field patterns to sample nginx JSON log lines,
and checks that attacks trigger the intended rule and normal traffic triggers none.

  python wazuh/tests/test_rules.py                 # run the tests
  python wazuh/tests/test_rules.py --write-samples # write sample-logs/web-attacks.log for wazuh-logtest

Limits: this uses Python's regex engine (PCRE-compatible for these patterns), not Wazuh itself.
ALWAYS confirm in your real Wazuh with wazuh-logtest (see docs/06-detection-rules.md).
"""
import json, os, re, sys
import xml.etree.ElementTree as ET

HERE = os.path.dirname(os.path.abspath(__file__))
RULES = os.path.join(HERE, "..", "rules", "local_rules.xml")
SAMPLES_OUT = os.path.join(HERE, "sample-logs", "web-attacks.log")

BROWSER = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/120.0 Safari/537.36"


def line(uri, ua=BROWSER, status=200, method="GET", ip="198.51.100.7"):
    return {"time": "2026-11-30T10:00:00+00:00", "srcip": ip, "request_method": method, "uri": uri,
            "status": status, "bytes": 512, "request_time": 0.004, "http_referer": "", "http_user_agent": ua,
            "host": "lab.example"}


# (description, log line, rule that MUST fire or None)
SAMPLES = [
    ("SQLi: quote OR 1=1 (encoded)", line("/rest/products/search?q=%27%20OR%201%3D1--"), "100110"),
    ("SQLi: quote OR (plain)", line("/rest/products/search?q=' OR '1'='1"), "100110"),
    ("SQLi: UNION SELECT", line("/rest/products/search?q=x%27%20UNION%20SELECT%20null--"), "100110"),
    ("SQLi: sleep()", line("/rest/products/search?q=1%3BSELECT%20sleep(5)"), "100110"),
    ("SQLi: information_schema", line("/rest/products/search?q=x union select table_name from information_schema.tables"), "100110"),
    ("XSS: script tag (encoded)", line("/rest/products/search?q=%3Cscript%3Ealert(1)%3C%2Fscript%3E"), "100111"),
    ("XSS: img onerror (plain)", line("/?q=<img src=x onerror=alert(1)>"), "100111"),
    ("path traversal: encoded", line("/ftp/..%2f..%2f..%2fetc%2fpasswd"), "100112"),
    ("path traversal: plain", line("/download?file=../../../../etc/passwd"), "100112"),
    ("command injection: ;cat", line("/?cmd=%3Bcat%20%2Fetc%2Fpasswd"), "100115"),
    ("command injection: pipe whoami", line("/ping?host=127.0.0.1%7Cwhoami"), "100115"),
    ("Log4Shell JNDI", line("/?x=%24%7Bjndi%3Aldap%3A%2F%2Flab.invalid%2Fa%7D"), "100116"),
    ("scanner UA: sqlmap", line("/", ua="sqlmap/1.7.2#stable (https://sqlmap.org)"), "100113"),
    ("scanner UA: nikto", line("/", ua="Mozilla/5.00 (Nikto/2.5.0) (Evasions:None) (Test:001)"), "100113"),
    ("sensitive file: .env", line("/.env"), "100114"),
    ("sensitive file: .git", line("/.git/config"), "100114"),
    ("admin probe: wp-login", line("/wp-login.php"), "100114"),
    ("admin probe: phpmyadmin", line("/phpmyadmin/"), "100114"),
    ("404 base rule", line("/probe-123", status=404), "100120"),
    ("failed web login base rule", line("/rest/user/login", status=401, method="POST"), "100125"),
    # normal traffic: must NOT trigger any detection rule
    ("normal: home page", line("/"), None),
    ("normal: search apple", line("/rest/products/search?q=apple"), None),
    ("normal: search with spaces", line("/rest/products/search?q=orange%20juice"), None),
    ("normal: search 'and' in words", line("/rest/products/search?q=bread%20and%20butter"), None),
    ("normal: apostrophe in text", line("/rest/products/search?q=l%27orange"), None),
    ("normal: image", line("/assets/public/images/products/apple_juice.jpg"), None),
    ("normal: API products", line("/api/Products"), None),
    ("normal: successful login", line("/rest/user/login", status=200, method="POST"), None),
    ("normal: 'cat' as a word", line("/search?q=cat%20food"), None),
]


def load_rules():
    rules = {}
    for r in ET.parse(RULES).getroot().iter("rule"):
        rules[r.get("id")] = {
            "level": int(r.get("level")),
            "parent": (r.findtext("if_sid") or "").strip() or None,
            "matched_sid": (r.findtext("if_matched_sid") or "").strip() or None,
            "frequency": r.get("frequency"),
            "timeframe": r.get("timeframe"),
            "decoded_as": (r.findtext("decoded_as") or "").strip() or None,
            "fields": [(f.get("name"), re.compile(f.text)) for f in r.findall("field")],
            "description": (r.findtext("description") or "").strip(),
            "mitre": [m.text for m in r.findall("mitre/id")],
        }
    return rules


def matches(rule_id, rules, event, _seen=None):
    rule = rules[rule_id]
    if rule["frequency"] or rule["matched_sid"]:
        return False  # correlation rules are checked structurally, not per event
    if rule["parent"] and not matches(rule["parent"], rules, event):
        return False
    return all(name in event and rx.search(str(event[name])) for name, rx in rule["fields"])


def main():
    rules = load_rules()
    failures = 0

    # 1. structure
    for rid, r in rules.items():
        for ref in (r["parent"], r["matched_sid"]):
            if ref and ref not in rules:
                print(f"FAIL structure: rule {rid} references missing rule {ref}")
                failures += 1
        if not (100100 <= int(rid) <= 100199):
            print(f"FAIL structure: rule id {rid} is outside the reserved 100100-100199 range")
            failures += 1
        if r["level"] >= 8 and not r["mitre"] and not r["frequency"]:
            print(f"WARN: rule {rid} has no MITRE mapping")
        if r["frequency"] and not (r["frequency"].isdigit() and r["timeframe"] and r["timeframe"].isdigit()):
            print(f"FAIL structure: rule {rid} has a bad frequency/timeframe")
            failures += 1

    # 2. samples
    if "--write-samples" in sys.argv:
        with open(SAMPLES_OUT, "w", encoding="utf-8") as f:
            for _, ev, _ in SAMPLES:
                f.write(json.dumps(ev, separators=(",", ":")) + "\n")
        print(f"wrote {SAMPLES_OUT}")
        return 0

    for desc, ev, expected in SAMPLES:
        fired = sorted(rid for rid in rules if matches(rid, rules, ev) and rid != "100100")
        ok = (expected in fired) if expected else (fired == [])
        print(f"{'PASS' if ok else 'FAIL'}  {desc:<34} fired={fired or '-'}  expected={expected or 'none'}")
        failures += 0 if ok else 1

    print()
    print("ALL TESTS PASSED" if not failures else f"{failures} FAILURE(S)")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
