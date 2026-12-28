#!/bin/bash
# Run after editing a file in shaders.
cd "$(dirname "$(realpath "$0")")/../shaders"
for file in *.frag; do
  /usr/lib/qt6/bin/qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o "$file.qsb" "$file" || exit 1
done
