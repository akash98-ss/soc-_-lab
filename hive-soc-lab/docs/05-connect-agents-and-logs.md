# 5. Connect the agent and check the logs 🔗

The **Wazuh agent** on the AWS target reads logs and sends them to the Wazuh server. The helper script from
step 4 already started it. Now confirm that it works.

## 1. Is the agent registered?

On the **Wazuh VM**:

```bash
sudo /var/ossec/bin/agent_control -l
```

You should see an agent called `web-target` with status **Active**. In the dashboard open **Agents**: it should show
the same.

> If the agent stays *Never connected*: check the tunnel (`ping 10.66.0.11`), then on the target run
> `sudo tail -n 30 /var/ossec/logs/ossec.log` and look for connection errors.

## 2. Is the nginx log being read?

On the target:

```bash
sudo grep -n "soc-web" /var/ossec/etc/ossec.conf        # the <localfile> block should be there
sudo grep -i "access.json" /var/ossec/logs/ossec.log    # "Analyzing file" means it is being read
curl -s -o /dev/null http://localhost/                  # generate one request
sudo tail -n 1 /var/log/soc-web/access.json             # shows a JSON line
```

## 3. See raw events while debugging (optional)

Normal traffic is level 0, so it does not create alerts. To see **every** event while testing, on the Wazuh VM:

```bash
sudo nano /var/ossec/etc/ossec.conf         # inside <global> set:  <logall_json>yes</logall_json>
sudo systemctl restart wazuh-manager
sudo tail -f /var/ossec/logs/archives/archives.json
```

Browse your Juice Shop and you should see your requests scroll by. **Turn `logall_json` back to `no` when
done**, because it stores everything and uses a lot of disk.

## 4. Built-in detections already work

Even before the custom rules, Wazuh watches the target's own system logs. Try three wrong SSH passwords against
the target (from an allowed IP) and look for **sshd authentication failed** alerts in the dashboard.

## Checklist ✅

- [ ] Agent `web-target` is Active
- [ ] nginx JSON log lines are being read
- [ ] You saw your own requests in `archives.json`, then switched `logall_json` back off
