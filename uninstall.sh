#!/bin/bash
# Go back to Omarchy's lock screen and screensaver and remove OmaDusk.
#
#   uninstall.sh [--yes] [--keep-settings]
#
# It asks before deleting your saved looks; --yes deletes them too, unless
# --keep-settings is given.
set -euo pipefail

main() {
  local here id yes=0 keep=0 option config=$HOME/.config/hypr/hyprland.lua answer
  here=$(dirname "$(realpath "$0")")
  id=$(jq -r .id "$here/manifest.json")
  for option in "$@"; do
    case $option in
      --yes | -y) yes=1 ;;
      --keep-settings) keep=1 ;;
      *) sed -n '2,7s/^# \{0,1\}//p' "$0"; exit 2 ;;
    esac
  done
  [[ $here == "$HOME/.config/omarchy/plugins/$id" ]] || { echo "OmaDusk is not installed from here." >&2; exit 1; }
  [[ $(omarchy-shell lock isLocked 2>/dev/null) != true ]] || { echo "Unlock the screen first." >&2; exit 1; }
  if (( ! yes )); then
    read -rp "Remove OmaDusk and go back to Omarchy's lock screen? [y/N] " answer || exit 1
    [[ $answer == [Yy]* ]] || exit 1
    if (( ! keep )); then
      read -rp "Delete your saved looks and quotes too? [y/N] " answer || answer=n
      [[ $answer == [Yy]* ]] || keep=1
    fi
  fi

  # First of all, so there is a working lock whatever happens next.
  if jq -e --arg id "$id" 'any(.plugins[]?; .id == $id)' ~/.config/omarchy/shell.json >/dev/null; then
    "$here/switch.sh" stock
  fi
  if [[ -f $config ]] && grep -qF 'require("hypr.omadusk-saver")' "$config"; then
    sed -i '/^-- OmaDusk as a screensaver$/d; /^require("hypr\.omadusk-saver")$/d' "$config"
  fi
  # A line someone changed by hand still needs the file.
  grep -qF 'hypr.omadusk-saver' "$config" 2>/dev/null || rm -f ~/.config/hypr/omadusk-saver.lua
  hyprctl reload >/dev/null || true
  rm -f ~/.local/share/applications/omadusk.desktop ~/.local/share/icons/hicolor/scalable/apps/omadusk.svg ~/.config/omarchy/hooks/post-update.d/90-omadusk
  rm -rf "${XDG_CACHE_HOME:-$HOME/.cache}/omadusk"
  (( keep )) || rm -f ~/.config/omarchy/omadusk.json ~/.config/omarchy/omadusk-{previous,mine}.json ~/.config/omarchy/omadusk-quotes.txt
  omarchy-plugin-remove "$id" --yes
  omarchy-restart-shell
  [[ ! -d ~/.config/omarchy/omadusk-looks ]] || echo "Looks you made yourself are still in ~/.config/omarchy/omadusk-looks."
  echo "OmaDusk is gone. Log out and in to finish."
}
main "$@"; exit
