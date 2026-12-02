#!/usr/bin/env bash
# Finishes the AWS target's setup AFTER the Wazuh manager's WireGuard keys exist.
#   sudo /opt/soc/target-finish-setup.sh <MANAGER_WIREGUARD_PUBLIC_KEY>
# It: (1) writes the WireGuard config, (2) points the Wazuh agent at the manager through the
# tunnel, (3) tells the agent to read the nginx JSON log, (4) starts everything.
set -euo pipefail

[ "$(id -u)" -eq 0 ] || { echo "Run with sudo."; exit 1; }
[ $# -eq 1 ] || { echo "Usage: sudo $0 <manager-wireguard-public-key>"; exit 1; }
# shellcheck disable=SC1091
source /opt/soc/lab.env
MGR_PUB="$1"
[[ "$MGR_PUB" =~ ^[A-Za-z0-9+/]{43}=$ ]] || { echo "That does not look like a WireGuard public key (44 characters ending in '=')."; exit 1; }

echo "[1/4] Writing WireGuard config"
cat > /etc/wireguard/wg0.conf << WG
[Interface]
Address = ${WG_IP}/24
ListenPort = 51820
PrivateKey = $(cat /etc/wireguard/private.key)

# The manager (your home lab) connects to us, so no Endpoint is needed here.
[Peer]
PublicKey = ${MGR_PUB}
AllowedIPs = ${MANAGER_WG_IP}/32
WG
chmod 600 /etc/wireguard/wg0.conf
systemctl enable wg-quick@wg0
systemctl restart wg-quick@wg0

echo "[2/4] Pointing the Wazuh agent at ${MANAGER_WG_IP}"
OSSEC=/var/ossec/etc/ossec.conf
sed -i "s|<address>.*</address>|<address>${MANAGER_WG_IP}</address>|" "$OSSEC"

echo "[3/4] Adding the nginx JSON log to the agent (once)"
if ! grep -q "/var/log/soc-web/access.json" "$OSSEC"; then
  perl -0777 -pi -e 's|(.*)</ossec_config>|$1  <localfile>\n    <log_format>json</log_format>\n    <location>/var/log/soc-web/access.json</location>\n  </localfile>\n</ossec_config>|s' "$OSSEC"
fi

echo "[4/4] Starting the Wazuh agent"
systemctl enable wazuh-agent
systemctl restart wazuh-agent

echo
echo "Done on the AWS side. This target's WireGuard public key (give it to the manager):"
cat /etc/wireguard/public.key
echo
echo "Next: start the tunnel on the manager (docs/04-wireguard-tunnel.md, step 4)."
