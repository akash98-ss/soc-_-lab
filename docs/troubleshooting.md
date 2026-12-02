# Troubleshooting 🔧

| Problem | What to check |
|---------|---------------|
| `terraform apply` says access denied | The IAM user lacks a permission. Read the error: it names the missing action. SSM read access is needed for the AMI lookup, or set `ami_id` yourself |
| `admin_cidr` validation error | You used `0.0.0.0/0` or forgot `/32`. Use `<your-ip>/32` |
| SSH to AWS times out | Your home IP changed. Update `admin_cidr`, run `terraform apply` |
| Juice Shop does not load | Wait 5 minutes after apply. On the target: `sudo docker ps` and `sudo tail /var/log/soc-lab-setup.log` |
| Setup log shows a package error | Egress must be open during setup (`lockdown_egress = false`) |
| No WireGuard handshake | UDP 51820 open in the security group? Correct `Endpoint`? Keys not swapped? |
| Agent stays "Never connected" | Tunnel up? `sudo tail -n 30 /var/ossec/logs/ossec.log` on the target |
| Agent refused: version | The agent is **newer** than the manager. Re-install the agent with `wazuh_version` equal to or older than the manager |
| No alerts for nginx events | `wazuh-logtest` the log line. Check rules are in `local_rules.xml` and the manager was restarted |
| Frequency rule never fires | See "Known things to verify" in [step 6](06-detection-rules.md) |
| Dashboard certificate warning | Expected (self-signed certificate) |
| Out of disk space on Wazuh | `logall_json` is still on. Set it back to `no` |
| `bad interpreter` or `^M` in a script on the server | Windows line endings (CRLF). The repo ships a `.gitattributes` that forces LF, and Terraform strips `\r`. If you still see it, run `git add --renormalize .` |
| Instance IP changed | You stopped and started it. Run `terraform output`, and update the WireGuard `Endpoint` |

Still stuck? Open an issue and include the **exact error text** (remove IPs, keys and passwords first).
