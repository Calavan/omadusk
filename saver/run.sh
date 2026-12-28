#!/bin/bash
# Show the screensaver until it is dismissed. Exits with 1 if it could not
# start. The launcher adds Omarchy's screensaver path as an argument that is
# not used here: Omarchy stops its screensaver by that name, so it stops this.
set -uo pipefail

here=$(dirname "$(realpath "$0")")
export OMARCHY_PATH=${OMARCHY_PATH:-/usr/share/omarchy}
work="${XDG_RUNTIME_DIR:?}/omadusk-saver"
mkdir -p -m 700 "$work"

exec 9>"$work/.lock"
flock -n 9 || exit 0

find "$work" -maxdepth 1 -type l -delete
for item in "$OMARCHY_PATH"/shell/*; do
  [[ ${item##*/} == shell.qml ]] || ln -s "$item" "$work/${item##*/}"
done
ln -s "$(dirname "$here")" "$work/lock"
ln -s "$here/shell.qml" "$work/shell.qml"

# Tied to this script, so it cannot be left covering the screen.
setpriv --pdeathsig TERM quickshell --no-color --path "$work" 9>&- &
child=$!
trap 'kill "$child" 2>/dev/null; wait "$child" 2>/dev/null; exit 0' TERM INT HUP
wait "$child"
status=$?
(( status == 0 )) || exit 1
