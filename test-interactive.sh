#!/bin/bash
#
# test-interactive.sh - Launch an interactive PC DOS test session
# ---------------------------------------------------------------------------
# Copyright (C) 2026 Gianpaolo Del Matto (The Phintage Collector)
#
# SPDX-License-Identifier: GPL-3.0-or-later
#
# This program is free software, distributed under the terms of
# the GNU General Public License version 3 or any later version.
#
# This program is distributed WITHOUT ANY WARRANTY.
# See the LICENSE file for details.
#

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
HARNESS_DIR="$PROJECT_DIR/harness"
echo "Available test cases:"
echo
for scenario in "$HARNESS_DIR"/DISTFILES/t??xx_*/t????_*; do
  [ -f "$scenario/TEST.MK" ] || continue
  name="${scenario##*/}"
  id="${name%%_*}"
  description="$(awk -v id="[$id]" '
    $1 == "@echo" && $2 == id && $3 != "PASSED" {
      sub(/^[[:space:]]*@echo[[:space:]]+\[[^]]+\][[:space:]]+/, "")
      sub(/[[:space:]]*>>.*/, "")
      print
      exit
    }' "$scenario/TEST.MK")"
  printf '  %s) %s\n' "$id" "${description:-${name#*_}}"
done

last_run="$PROJECT_DIR/BUILD/test/LASTRUN"
if [ -s "$last_run" ] && IFS='|' read -r last_id _ < "$last_run"; then
  printf '  I) Inspect last test (%s)\n' "$last_id"
fi

echo
read -r -p "Test ID or I (e.g. t0201): " id

case "$id" in
  I|i) exec "$PROJECT_DIR/test.sh" --inspect ;;
esac

exec "$PROJECT_DIR/test.sh" --no-refresh --clean-metadata --interactive "$id"
