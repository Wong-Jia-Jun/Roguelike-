#!/bin/sh
# Finds script errors quickly: tools/check.sh [name ...]   (names in scripts/, without .gd)
cd "$(dirname "$0")/.."
for f in ${@:-engine rooms skills hooks folk legacy foes run battle_view main moves ui}; do timeout 20 godot --headless --path . --check-only -s scripts/$f.gd > /tmp/check_$f.log 2>&1 & done; wait
grep -hA1 "Parse Error" /tmp/check_*.log | grep -v "^--" | paste - - | sort -u | head -20
rm -f /tmp/check_*.log
