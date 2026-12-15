#!/usr/bin/env bash
# From the project root. Requires fonttools and fonts-noto-cjk.
set -euo pipefail
fonts_dir="${NOTO_CJK_DIR:-/usr/share/fonts/opentype/noto}"
letters=$(mktemp)
trap 'rm -f "$letters"' EXIT
cat scripts/*.gd > "$letters"
echo '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz章一二三四五六七八九十百棺夜行鬼門幇鐵山上卷壹死生ⅠⅡⅢⅣⅤⅥ▪◆◇·★●○◀▶‹›— 千字文' >> "$letters"
for w in Bold Regular; do
  pyftsubset "$fonts_dir/NotoSerifCJK-$w.ttc" --font-number=1 --text-file="$letters" --output-file="fonts/$w.otf"
done
if [[ -n "${BRUSH_TTF:-}" ]]; then
  pyftsubset "$BRUSH_TTF" --text="百棺夜行鬼門幇鐵山上卷壹死生" --output-file=fonts/brush.ttf
fi
