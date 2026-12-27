#!/bin/sh
# Reads and changes what NetworkManager keeps about a saved Wi-Fi network, by the name of the network: its profile can have
# another one.
#   wifi-network.sh password NAME
#   wifi-network.sh bands NAME          the chosen band, and then "in use:frequency MHz:signal" for each point in range
#   wifi-network.sh set-band NAME BAND  "bg" (2.4 GHz), "a" (5 GHz), or "" for any
name=$2

profiles() {
    for id in $(nmcli -t -f UUID,TYPE connection show | sed -n 's/:802-11-wireless$//p'); do
        [ "$(nmcli -e no -g 802-11-wireless.ssid connection show "$id")" = "$name" ] || continue
        # Not the hotspot.
        [ "$(nmcli -g 802-11-wireless.mode connection show "$id")" != ap ] || continue
        echo "$id"
    done
}

case $1 in
password)
    for id in $(profiles); do
        password=$(nmcli -e no -s -g 802-11-wireless-security.psk connection show "$id")
        [ -z "$password" ] || { printf %s "$password"; exit; }
    done
    ;;
bands)
    id=$(profiles | head -n 1)
    [ -n "$id" ] || exit 1
    echo "$(nmcli -g 802-11-wireless.band connection show "$id")"
    nmcli -t -e no -f IN-USE,FREQ,SIGNAL,SSID device wifi list --rescan no | while IFS= read -r line; do
        [ "${line#*:*:*:}" != "$name" ] || echo "${line%":$name"}"
    done
    ;;
set-band)
    for id in $(profiles); do
        before=$(nmcli -g 802-11-wireless.band connection show "$id")
        nmcli connection modify "$id" 802-11-wireless.channel "" 802-11-wireless.band "$3" || exit 1
        # In use: it applies on connecting again.
        [ "$(nmcli -g GENERAL.STATE connection show "$id")" = activated ] || continue
        nmcli --wait 30 connection up "$id" >/dev/null && continue
        nmcli connection modify "$id" 802-11-wireless.band "$before"
        nmcli --wait 30 connection up "$id" >/dev/null
        exit 1
    done
    ;;
esac
