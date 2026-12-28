#!/bin/bash
# Turn OmaDusk on, after "omarchy plugin add". It adds three things outside its
# own folder, and uninstall.sh takes each of them away again:
#   - an entry in the app menu
#   - a check that runs after each Omarchy update
#   - one line in ~/.config/hypr/hyprland.lua for the screensaver, if you agree
#
#   setup.sh [--yes] [--no-screensaver | --screensaver]
#
# --yes answers yes to every question. --screensaver sets up only that part.
set -euo pipefail

here=$(dirname "$(realpath "$0")")
id=$(jq -r .id "$here/manifest.json")
yes=0 part=all
for option in "$@"; do
  case $option in
    --yes | -y) yes=1 ;;
    --screensaver) part=screensaver ;;
    --no-screensaver) part=lock ;;
    *) sed -n '2,12s/^# \{0,1\}//p' "$0"; exit 2 ;;
  esac
done

ask() {
  (( yes )) && return 0
  local answer
  read -rp "$1 [Y/n] " answer || return 1
  [[ -z $answer || $answer == [Yy]* ]]
}

screensaver() {
  local config=$HOME/.config/hypr/hyprland.lua line='require("hypr.omadusk-saver")'
  if [[ ! -f $config ]]; then
    echo "No $config, so the screensaver was not set up. The lock screen works without it." >&2
    return 1
  fi
  cp "$here/omadusk-saver.lua" ~/.config/hypr/
  if ! grep -qF "$line" "$config"; then
    cp "$config" "$config.before-omadusk"
    printf '\n-- OmaDusk as a screensaver\n%s\n' "$line" >>"$config"
  fi
  hyprctl reload >/dev/null
}

[[ $here == "$HOME/.config/omarchy/plugins/$id" ]] || {
  echo "Add it to Omarchy first: omarchy plugin add https://github.com/Calavan/omadusk.git" >&2; exit 1; }
[[ $(omarchy-shell lock isLocked 2>/dev/null) != true ]] || { echo "Unlock the screen first." >&2; exit 1; }

if [[ $part == screensaver ]]; then
  screensaver
  omarchy-restart-shell
  exit 0
fi

# All of these come with Omarchy; someone may have removed one.
missing=()
for need in ffmpeg:ffmpeg magick:imagemagick python3:python; do
  command -v "${need%%:*}" >/dev/null || missing+=("${need#*:}")
done
[[ -d /usr/lib/qt6/qml/QtMultimedia ]] || missing+=(qt6-multimedia)
if (( ${#missing[@]} )); then
  echo "Animations and some pictures need: ${missing[*]}"
  if ask "Install them?"; then omarchy-pkg-add "${missing[@]}"; else echo "Going on without them."; fi
fi

mkdir -p ~/.local/share/applications ~/.config/omarchy/hooks/post-update.d
cp "$here/omadusk.desktop" ~/.local/share/applications/
mkdir -p ~/.local/share/icons/hicolor/scalable/apps
cp "$here/omadusk.svg" ~/.local/share/icons/hicolor/scalable/apps/
touch ~/.local/share/icons/hicolor   # so an older list of icons is not trusted
cat >~/.config/omarchy/hooks/post-update.d/90-omadusk <<HOOK
#!/bin/bash
# Checks OmaDusk after an Omarchy update, and goes back to Omarchy's lock if it broke.
check="\$HOME/.config/omarchy/plugins/$id/check-update.sh"
[[ ! -x \$check ]] || exec "\$check"
HOOK
chmod +x ~/.config/omarchy/hooks/post-update.d/90-omadusk

# A first look, only for someone who has none. It follows the desktop's picture.
[[ -e ~/.config/omarchy/omadusk.json ]] ||
  echo '{"everywhere": {"design": "duo", "motion": "pan"}}' >~/.config/omarchy/omadusk.json

if [[ $part == all ]] && ask "Use OmaDusk for the screensaver too? This adds one line to your Hyprland settings."; then
  screensaver || true
fi

# Goes back to Omarchy's lock by itself if this one does not start.
"$here/switch.sh" own
echo
echo "Done. Open OmaDusk from the app menu to choose a look."
echo "To remove it: ~/.config/omarchy/plugins/$id/uninstall.sh"
