#!/bin/bash
# Bring Omarchy's changes to its lock into this copy. Changes files here only.
set -euo pipefail
cd "$(dirname "$(realpath "$0")")"
new="${OMARCHY_PATH:-/usr/share/omarchy}/shell/plugins/lock"
status=0
for f in Service.qml LockView.qml FingerprintModel.js poster.sh; do
  git merge-file -L mine -L old -L omarchy "../$f" "stock/$f" "$new/$f" || { echo "$f needs a hand: look for <<<<<<<"; status=1; }
done
diff -u stock/manifest.json "$new/manifest.json" || echo "The manifest changed too: check ../manifest.json"
diff -rq stock "$new" || true
cp -aL "$new/." stock/
(cd stock && sha256sum FingerprintModel.js LockView.qml Service.qml manifest.json poster.sh) >../stock.sha256
echo "Now run: python3 dev/tests/run.py && python3 dev/tests/hyprland.py"
exit $status
