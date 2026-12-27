#!/bin/sh
# Saves the hotspot as a profile of NetworkManager, and turns it on. Hotspot.qml runs this, with the password in the input:
# anyone can read the arguments of a program.
#   hotspot.sh PROFILE DEVICE NAME BAND TURN_ON     BAND is "bg" (2.4 GHz) or "a" (5 GHz), and TURN_ON is true or false
# Prints "refused" when 5 GHz is not possible and it uses 2.4 GHz.
profile=$1 device=$2 name=$3 band=$4 turn_on=$5
folder=$(dirname "$0")

nmcli -g connection.id connection show "$profile" >/dev/null 2>&1 ||
    nmcli connection add type wifi con-name "$profile" ifname "$device" autoconnect no ssid "$name" >/dev/null || exit
nmcli connection modify "$profile" 802-11-wireless.ssid "$name" 802-11-wireless.mode ap \
    802-11-wireless.band bg 802-11-wireless.channel "" 802-11-wireless.channel-width auto \
    ipv4.method shared ipv6.method ignore 802-11-wireless-security.key-mgmt wpa-psk 802-11-wireless-security.proto rsn \
    802-11-wireless-security.pairwise ccmp 802-11-wireless-security.group ccmp 802-11-wireless-security.pmf disable \
    802-11-wireless-security.psk 00000000 || exit
nmcli connection edit "$profile" >/dev/null || exit
[ "$turn_on" = true ] || exit 0

if [ "$(nmcli radio wifi)" = disabled ]; then
    nmcli radio wifi on
    sleep 3
fi
if [ "$band" = a ]; then
    channel=$(python3 "$folder/hotspot-channel.py" "$device" 0)
    if [ -z "$channel" ]; then
        # It has to look at the networks around, and it cannot while it shares.
        nmcli connection down "$profile" >/dev/null 2>&1
        nmcli device wifi rescan >/dev/null 2>&1
        channel=$(python3 "$folder/hotspot-channel.py" "$device" 15)
    fi
    if [ -n "$channel" ]; then
        nmcli connection modify "$profile" 802-11-wireless.band a 802-11-wireless.channel "${channel% *}" \
            802-11-wireless.channel-width "${channel#* }" &&
            nmcli --wait 20 connection up "$profile" >/dev/null && exit
        nmcli connection modify "$profile" 802-11-wireless.band bg 802-11-wireless.channel "" 802-11-wireless.channel-width auto
    fi
    echo refused
fi
nmcli --wait 20 connection up "$profile" >/dev/null
