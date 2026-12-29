#!/bin/bash
# Run after editing a file in shaders.
#   compile-effects.sh         compile every .frag into the .frag.qsb beside it
#   compile-effects.sh check   compile them again elsewhere, change nothing, and
#                              fail unless each is byte for byte the one here
# Another version of the compiler can give other bytes, so this one is fixed.
# To move to a new one, change it here and in .github/workflows/shaders.yml.
set -euo pipefail
version="6.12.1"
qsb=/usr/lib/qt6/bin/qsb
cd "$(dirname "$(realpath "$0")")/../shaders"

found=$("$qsb" --version)
[[ $found == "qsb $version" ]] || { echo "This needs qsb $version, and here is: $found" >&2; exit 1; }

compile() { "$qsb" --glsl "100 es,120,150" --hlsl 50 --msl 12 -o "$2" "$1"; }

case ${1:-} in
  "")
    for file in *.frag; do compile "$file" "$file.qsb"; done ;;
  check)
    new=$(mktemp -d)
    trap 'rm -rf "$new"' EXIT
    bad=0
    echo "$found"
    for file in *.frag; do
      compile "$file" "$new/$file.qsb"
      if cmp "$new/$file.qsb" "$file.qsb"; then
        sha256sum "$file" "$file.qsb"
      else
        echo "$file.qsb is not what $file compiles to" >&2; bad=1
      fi
    done
    # A compiled file without its source could not be checked.
    for file in *.qsb; do
      [[ -f ${file%.qsb} ]] || { echo "$file has no source" >&2; bad=1; }
    done
    (( ! bad )) || exit 1
    echo "Every compiled shader matches its source." ;;
  *) echo "Usage: $0 [check]" >&2; exit 2 ;;
esac
