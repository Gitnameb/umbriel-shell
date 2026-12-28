# Hands the network over to NetworkManager.
. "$(dirname "$0")/../common.sh"

step "Network" "Red"
run python3 -I "$(dirname "$0")/network.py" "$state"
run systemctl enable NetworkManager.service bluetooth.service
