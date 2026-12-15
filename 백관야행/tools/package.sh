#!/usr/bin/env bash
# Package existing exports from the project root. Run after exporting all presets.
set -euo pipefail
mkdir -p build
for platform in windows linux web; do
  folder="build/$platform"
  case "$platform" in
    windows) test -s "$folder/Baekgwan.exe";;
    linux) test -x "$folder/Baekgwan.x86_64";;
    web) test -s "$folder/index.html" && test -s "$folder/index.pck" && test -s "$folder/index.wasm";;
  esac
  mkdir -p "$folder/docs" "$folder/fonts"
  cp README.md "$folder/"
  cp docs/Godot-*.txt "$folder/docs/"
  cp fonts/*-OFL.txt "$folder/fonts/"
  (cd "$folder" && zip -q -FS -r "../Baekgwan-$platform.zip" .)
done
zip -q -FS -r build/Baekgwan-source.zip .gitignore README.md main.tscn project.godot export_presets.cfg art audio fonts scripts tests tools docs
(cd build && for file in Baekgwan-*.zip; do unzip -tq "$file"; done && sha256sum Baekgwan-*.zip >SHA256SUMS)
