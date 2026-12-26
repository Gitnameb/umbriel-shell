#!/bin/sh
# Prepares wayvnc for the virtual screen: password, keys and configuration, in the folder $1. $2 is the port and $3 the
# keyboard layout. Prints the password and then the addresses of this computer, the one of the internet first.
set -eu
umask 077
mkdir -p "$1"
cd "$1"

[ -s password ] || tr -d - < /proc/sys/kernel/random/uuid | cut -c 1-10 > password
[ -s rsa.pem ] || openssl genrsa -traditional -out rsa.pem 2048 2> /dev/null
[ -s key.pem ] || openssl ecparam -name secp384r1 -genkey -noout -out key.pem

main=$(ip -o -4 route show default | sed -n '1s/.* dev \([^ ]*\).*/\1/p')
all=$(ip -o -4 addr show up scope global | awk -v main="$main" '
    $2 !~ /^(docker|br-|virbr|veth|tun|tap|wg)/ { sub("/.*", "", $4); print ($2 == main ? 0 : 1), $4 }' | sort -n | cut -d ' ' -f 2)

# Applications check that the certificate is for the address they connect to.
names=$(for address in $all; do printf ',IP:%s' "$address"; done)
if [ ! -s cert.pem ] || [ "$(cat names 2> /dev/null)" != "$names" ]; then
    openssl req -x509 -key key.pem -sha384 -days 3650 -out cert.pem -subj "/CN=$(uname -n)" \
        -addext "subjectAltName=DNS:$(uname -n)$names" 2> /dev/null
    printf %s "$names" > names
fi

cat > config << EOF
address=0.0.0.0
port=$2
enable_auth=true
username=screen
password=$(cat password)
use_relative_paths=true
rsa_private_key_file=rsa.pem
private_key_file=key.pem
certificate_file=cert.pem
EOF
case $3 in
    '') ;;
    *'('*) printf 'xkb_layout=%s\nxkb_variant=%s\n' "${3%%(*}" "$(echo "$3" | sed 's/.*(\(.*\))/\1/')" >> config ;;
    *) printf 'xkb_layout=%s\n' "$3" >> config ;;
esac

cat password
echo "$all"
