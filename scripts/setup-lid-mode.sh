#!/usr/bin/env bash
# One-time setup for Wallwake's "Keep awake with lid closed" mode.
# Lets YOUR user run exactly two commands as root without a password:
#   /usr/bin/pmset -a disablesleep 1
#   /usr/bin/pmset -a disablesleep 0
# Nothing else. Remove it any time with: scripts/setup-lid-mode.sh --remove
set -euo pipefail

FILE=/etc/sudoers.d/wallwake
USER_NAME="${SUDO_USER:-$(id -un)}"

if [[ "${1:-}" == "--remove" ]]; then
    sudo rm -f "$FILE"
    sudo /usr/bin/pmset -a disablesleep 0
    echo "Removed $FILE and reset sleep."
    exit 0
fi

TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT
printf '%s ALL=(root) NOPASSWD: /usr/bin/pmset -a disablesleep 1, /usr/bin/pmset -a disablesleep 0\n' "$USER_NAME" > "$TMP"

echo "This will install the following rule (validated with visudo first):"
echo
sed 's/^/    /' "$TMP"
echo
sudo /usr/sbin/visudo -cf "$TMP" >/dev/null
sudo install -m 0440 -o root -g wheel "$TMP" "$FILE"
sudo -k
sudo -n /usr/bin/pmset -a disablesleep 0 && echo "OK: installed $FILE and verified it works without a password."
