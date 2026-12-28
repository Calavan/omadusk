#!/bin/bash
# Set when Omarchy's screensaver and lock start, in seconds without input:
# timing.sh SCREENSAVER LOCK. Written the way Omarchy's own commands do it.
set -euo pipefail
export OMARCHY_PATH=${OMARCHY_PATH:-/usr/share/omarchy}
source "$OMARCHY_PATH/bin/omarchy-shell-config"

[[ $# -eq 2 && $1 =~ ^[0-9]{1,5}$ && $2 =~ ^[0-9]{1,5}$ ]] || fail "expected two numbers of seconds"
start=$((10#$1)) lock=$((10#$2))
(( start >= 30 )) || fail "the screensaver cannot start that soon"
if (( lock == 0 )); then
  # Only if it already is: this never switches the lock off.
  [[ $(jq '.idle.lock' "$(source_file)") == 0 ]] || fail "the lock stays on"
else
  (( lock > start )) || fail "the lock comes after the screensaver"
fi
commit "$NORMALIZE | .idle = ((.idle | object_or_empty) + {screensaver: \$start, lock: \$lock})" --argjson start "$start" --argjson lock "$lock"
