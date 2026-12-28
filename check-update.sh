#!/bin/bash
# Run after each Omarchy update. A copied lock no longer receives Omarchy's own
# lock fixes, so say when there are some. If this lock can no longer load, a
# lock request would do nothing, so go back to Omarchy's lock at once.
set -uo pipefail

here=$(dirname "$(realpath "$0")")
export OMARCHY_PATH=${OMARCHY_PATH:-/usr/share/omarchy}
stock="$OMARCHY_PATH/shell/plugins/lock"

# Switched off in the app: Omarchy's own lock is in use, so nothing to say.
if ! jq -e 'any(.plugins[]?; .id == "io.github.calavan.omadusk")' "$HOME/.config/omarchy/shell.json" >/dev/null 2>&1; then
  echo "Lock screen: Omarchy's own is in use."
  exit 0
fi

loads() {
  local work item result
  # It needs a desktop to load in, though it opens no window.
  [[ -n ${WAYLAND_DISPLAY:-} ]] || { echo "No desktop; the lock was not tested." >&2; return 0; }
  work=$(mktemp -d) || return 0
  for item in "$OMARCHY_PATH"/shell/*; do
    [[ ${item##*/} == shell.qml ]] || ln -s "$item" "$work/${item##*/}"
  done
  cat >"$work/shell.qml" <<'QML'
import QtQuick
import Quickshell
ShellRoot {
  // Loaded by file address, as the desktop shell does.
  Timer {
    interval: 1
    running: true
    onTriggered: {
      var bad = ["Service", "LockView", "Scenery", "Look", "Stage"].filter(function(name) {
        var part = Qt.createComponent("file://" + Quickshell.env("LOCK_DIR") + "/" + name + ".qml")
        if (part.status !== Component.Ready) console.log(part.errorString())
        return part.status !== Component.Ready
      })
      console.log(bad.length ? "LOCK_BROKEN " + bad.join(" ") : "LOCK_LOADS")
      Qt.quit()
    }
  }
}
QML
  result=$(LOCK_DIR="$here" timeout 20 quickshell --no-color --path "$work" 2>&1)
  rm -rf "$work"
  [[ $result == *LOCK_BROKEN* ]] && { echo "$result" >&2; return 1; }
  [[ $result == *LOCK_LOADS* ]] || echo "Could not test the lock: $result" >&2
  return 0
}

if ! loads; then
  omarchy-plugin-disable io.github.calavan.omadusk
  omarchy-notification-send -u critical "Lock screen switched back to Omarchy's" \
    "The update broke OmaDusk, so it was turned off. Look for a new version: omarchy plugin update io.github.calavan.omadusk"
  exit 1
fi

if ! (cd "$stock" && sha256sum --status --check "$here/stock.sha256"); then
  omarchy-notification-send -u normal --sticky "Omarchy changed its lock screen" \
    "OmaDusk still works but does not have the change. Look for a new version: omarchy plugin update io.github.calavan.omadusk"
  exit 0
fi
echo "Lock screen: no changes."
