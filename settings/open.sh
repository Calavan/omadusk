#!/bin/bash
# Open the lock screen settings window. It is its own small program, separate
# from the desktop shell and the lock, and never locks the screen.
set -euo pipefail

here=$(dirname "$(realpath "$0")")
export OMARCHY_PATH=${OMARCHY_PATH:-/usr/share/omarchy}
work="${XDG_RUNTIME_DIR:?}/omadusk-settings"
mkdir -p -m 700 "$work"

# One window at a time.
exec 9>"$work/.lock"
if ! flock -n 9; then
  omarchy-launch-or-focus "^omadusk$" -- true
  exit 0
fi

find "$work" -maxdepth 1 -type l -delete
for item in "$OMARCHY_PATH"/shell/*; do
  [[ ${item##*/} == shell.qml ]] || ln -s "$item" "$work/${item##*/}"
done
ln -s "$(dirname "$here")" "$work/lock"
ln -s "$here/Settings.qml" "$work/shell.qml"
# Plain edges on letters: the colored ones show as fringes.
export QSG_DISTANCEFIELD_ANTIALIASING=gray
exec quickshell --no-color --path "$work" 9>&9
