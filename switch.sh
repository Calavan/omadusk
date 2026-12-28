#!/bin/bash
# Choose which lock screen this PC uses: switch.sh stock|own. "stock" turns this
# plugin off, so none of its code handles locking, and Omarchy's own lock is
# back. Saved looks and the screensaver stay as they are.
# If "own" cannot start, Omarchy's is switched back on.
set -uo pipefail
here=$(dirname "$(realpath "$0")")
export OMARCHY_PATH=${OMARCHY_PATH:-/usr/share/omarchy}
config=$HOME/.config/omarchy/shell.json
exec 9>&-   # the settings window's own "one at a time" lock

[[ $# -eq 1 && ( $1 == stock || $1 == own ) ]] || { echo "Usage: switch.sh stock|own" >&2; exit 2; }
[[ $(omarchy-shell lock isLocked 2>/dev/null) != true ]] || { echo "Unlock the screen first." >&2; exit 1; }

stock() {
  omarchy-plugin-disable io.github.calavan.omadusk
  # Turning a copy off turns the original on. Make sure: there must be a lock.
  if jq -e '.disabledPlugins // [] | index("omarchy.lock")' "$config" >/dev/null; then
    omarchy-plugin-enable omarchy.lock
  fi
  omarchy-restart-shell
}
# The lock answers and can check a password, and it is the one asked for.
ready() {
  for _ in {1..60}; do
    if [[ $(omarchy-shell lock status 2>/dev/null) == *'"passwordPam":true'* ]] &&
      jq -e --arg kind "$1" 'any(.plugins[]?; .id == "io.github.calavan.omadusk") == ($kind == "own")' "$config" >/dev/null; then
      return 0
    fi
    sleep 0.5
  done
  return 1
}

if [[ $1 == stock ]]; then
  stock
  ready stock && { echo "Omarchy's lock screen is on."; exit 0; }
  echo "Omarchy's lock screen did not answer. Log out and in before relying on it." >&2
  exit 1
fi

# check-update.sh tries loading it first, and says when Omarchy changed its lock while this one was off.
if omarchy-plugin-enable io.github.calavan.omadusk && "$here/check-update.sh" && omarchy-restart-shell && ready own; then
  echo "Your own lock screen is on."
  exit 0
fi
stock
echo "Your own lock screen did not start, so Omarchy's is on." >&2
exit 1
