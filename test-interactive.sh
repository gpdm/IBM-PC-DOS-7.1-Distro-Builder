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
IMAGE_DIR="$PROJECT_DIR/BUILD/test/images"
DOSBOX_BIN=${DOSBOX_BIN:-/Applications/DOSBox-X.app/Contents/MacOS/dosbox-x}

[ -d "$IMAGE_DIR" ] || {
  echo "ERROR: test images missing. Run test.sh first." >&2
  exit 1
}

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

echo
read -r -p "Test ID (e.g. t0201): " id

for conf in "$HARNESS_DIR"/DISTFILES/t??xx_*/"${id}"_*/"${id}"_dosbox*.conf; do
  [ -f "$conf" ] || continue

  # For FAT16 partitioning, use the config without automated keystrokes.
  case "$conf" in
    *-fdisk.conf) continue ;;
  esac

  echo "Loading $id in DOSBox-X ..."
  echo "Use F5 or F8 during boot to bypass or step through the guest startup."
  cd "$IMAGE_DIR"
  exec "$DOSBOX_BIN" -defaultdir "$IMAGE_DIR" -conf "$conf" -set "cpu turbo=false" -set "cpu turbo stop on key=false" -set "cycles=10000"
done

echo "ERROR: unknown test case: $id" >&2
exit 1
