#!/bin/sh
# wifi-network.sh password NAME: the password that NetworkManager keeps for a saved Wi-Fi network, by the name of the network: its
# profile can have another one. Quickshell does not give the secrets.
[ "$1" = password ] || exit 2
for id in $(nmcli -t -f UUID,TYPE connection show | sed -n 's/:802-11-wireless$//p'); do
    [ "$(nmcli -e no -g 802-11-wireless.ssid connection show "$id")" = "$2" ] || continue
    # Not the hotspot.
    [ "$(nmcli -g 802-11-wireless.mode connection show "$id")" != ap ] || continue
    password=$(nmcli -e no -s -g 802-11-wireless-security.psk connection show "$id")
    [ -z "$password" ] || { printf %s "$password"; exit; }
done
