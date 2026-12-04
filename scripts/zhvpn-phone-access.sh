#!/bin/sh
# Hub-local SSH and ADB use OUTPUT and are outside this forwarding rule.
set -eu

chain=ZHVPN_PHONE_ADMIN
phone=10.66.0.101/32

case "${1:-}" in
    up)
        iptables-restore -w 5 --noflush <<'RULES'
*filter
:ZHVPN_PHONE_ADMIN - [0:0]
-A ZHVPN_PHONE_ADMIN -s 10.66.0.40/32 -p tcp --dport 2022 -j ACCEPT
-A ZHVPN_PHONE_ADMIN -s 10.66.0.100/32 -p tcp --dport 2022 -j ACCEPT
-A ZHVPN_PHONE_ADMIN -j DROP
COMMIT
RULES
        if ! iptables -w 5 -C FORWARD -i wg0 -o wg0 -d "$phone" -p tcp -m multiport --dports 2022,5555 -j "$chain" 2>/dev/null; then
            iptables -w 5 -I FORWARD 1 -i wg0 -o wg0 -d "$phone" -p tcp -m multiport --dports 2022,5555 -j "$chain"
        fi
        ;;
    down)
        if iptables -w 5 -C FORWARD -i wg0 -o wg0 -d "$phone" -p tcp -m multiport --dports 2022,5555 -j "$chain" 2>/dev/null; then
            iptables -w 5 -D FORWARD -i wg0 -o wg0 -d "$phone" -p tcp -m multiport --dports 2022,5555 -j "$chain"
        fi
        if iptables -w 5 -L "$chain" -n >/dev/null 2>&1; then
            iptables -w 5 -F "$chain"
            iptables -w 5 -X "$chain"
        fi
        ;;
    *)
        printf 'Usage: %s up|down\n' "$0" >&2
        exit 2
        ;;
esac
