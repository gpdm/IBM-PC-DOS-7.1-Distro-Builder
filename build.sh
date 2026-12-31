#!/usr/bin/env bash
#
# IBM PC DOS 7.1 distribution builder.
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

set -euo pipefail
export LC_ALL=C

VERSION="0.1"
PROJECT_NAME="PCDOS71"
PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
BUILD_DIR="$PROJECT_DIR/BUILD"
CACHE_DIR="$BUILD_DIR/cache"
EXTRACTED_DIR="$BUILD_DIR/extracted"
PAYLOAD_DIR="$BUILD_DIR/payload"
IMAGE_DIR="$BUILD_DIR/images"
SOURCES_FILE="$PROJECT_DIR/sources.conf"
FILES_FILE="$PROJECT_DIR/files.conf"
DISTFILES_DIR="$PROJECT_DIR/DISTFILES"
LOG_DIR="$PROJECT_DIR/LOGS/BUILD"
BUILD_LOG="$LOG_DIR/BUILD.LOG"
ARTIFACT_DIR="$LOG_DIR/ARTIFACT"
BUILD_MK="$PROJECT_DIR/harness/build/MAKEFILE"

# Build option defaults are defined in lib/build/common.sh.
# This builder does not compress executables yet.
UPX_MODE=NO

PINS=()
FILE_ROWS=()

source "$PROJECT_DIR/lib/build/common.sh"

# -----------------------
# Functions
# -----------------------

# Function: extract_sources
# Extract the PC DOS 2000 CD and IBM ServerGuide Scripting Toolkit.
extract_sources () {
  local iso="$STAGE_DIR/PC-DOS_2000.iso"
  local pcdos2000="$STAGE_DIR/extracted/pcdos2000"
  local ibm_sgtk="$STAGE_DIR/extracted/ibm_sgtk"
  local toolkit

  mkdir -p "$pcdos2000" "$ibm_sgtk"

  echo 'Extract PC DOS 2000 archive'
  extract pcdos2000 'IBM PC-DOS 2000/PC-DOS_2000.iso' "$iso"

  echo 'Extract PC DOS 2000 CD'
  7zz x -y "-o$pcdos2000" -- "$iso" || die 'cannot extract PC DOS 2000 CD'

  echo 'Extract IBM ServerGuide Scripting Toolkit'
  toolkit="$(archive_name ibm_sgtk)" || die 'missing source component: ibm_sgtk'
  unzip -q "$CACHE_DIR/$toolkit" -d "$ibm_sgtk" || die 'cannot extract IBM ServerGuide Scripting Toolkit'

  rm -rf "$EXTRACTED_DIR/pcdos2000" "$EXTRACTED_DIR/ibm_sgtk"
  mv "$pcdos2000" "$ibm_sgtk" "$EXTRACTED_DIR/"
}

# Function: prepare_base_payload
# Assemble the PC DOS 2000 baseline and overlay the PC DOS 7.1 files.
prepare_base_payload () {
  local payload="$STAGE_DIR/payload"
  local pcdos2000="$EXTRACTED_DIR/pcdos2000/DOSFILES"
  local ibm_sgtk="$EXTRACTED_DIR/ibm_sgtk/sgdeploy/sgtk/DOS"

  mkdir -p "$payload"

  echo 'Prepare PC DOS 2000 baseline'
  cp -R "$pcdos2000/." "$payload/" || die 'cannot copy PC DOS 2000 files'

  echo 'Overlay PC DOS 7.1 files'
  cp -Rf "$ibm_sgtk/." "$payload/" || die 'cannot overlay PC DOS 7.1 files'

  apply_patches "$payload"

  rm -rf "$PAYLOAD_DIR"/*
  mv "$payload"/* "$PAYLOAD_DIR/"
}

# Function: apply_patches
# Apply the hex patches to the matching payload files.
# Parameters:
# - $1: Payload directory
apply_patches () {
  local payload="$1" patches="$DISTFILES_DIR/patches"
  local hex="$STAGE_DIR/patch.hex" patched="$STAGE_DIR/patched.bin"
  local dirs dir target file patch_file

  [ -d "$patches" ] || return 0
  dirs="$(find "$patches" -type f -name '*.patch' -exec dirname {} \; | sort -u)" || die 'cannot list patches'
  [ -n "$dirs" ] || return 0

  while IFS= read -r dir; do
    [ "$dir" != "$patches" ] || die "missing target directory: $dir"
    target="${dir#"$patches/"}"

    file="$(cd "$payload" && find . -type f -ipath "./$target")" || die "cannot find patch target: $target"
    [ -n "$file" ] || die "missing patch target: $target"
    [[ "$file" != *$'\n'* ]] || die "ambiguous patch target: $target"
    file="${file#./}"

    decompress_executable "$payload" "$file"

    xxd -g 1 -c 16 "$payload/$file" > "$hex" || die "cannot dump file: $file"

    for patch_file in "$dir"/*.patch; do
      [ -f "$patch_file" ] || continue
      echo "Apply patch: $file (${patch_file##*/})"
      patch -f -F 0 "$hex" "$patch_file" || die "cannot apply patch: $patch_file"
    done

    xxd -r "$hex" > "$patched" || die "cannot restore binary: $file"
    [ -s "$patched" ] || die "empty patched file: $file"
    mv -f "$patched" "$payload/$file" || die "cannot replace patched file: $file"
  done <<< "$dirs"

  rm -f "$hex"
}

# Function: run_build
# Perform the build stages in the order defined in harness/build/MAKEFILE.
run_build () {
  echo '[bld00xx] BUILD: Assemble PC DOS 7.1 payload'

  echo '[bld001] Load source definitions'
  load_sources
  echo '[bld001] PASSED'

  echo '[bld002] Fetch and verify source archives'
  fetch_sources
  echo '[bld002] PASSED'

  echo '[bld003] Extract source archives'
  extract_sources
  echo '[bld003] PASSED'

  echo '[bld004] Assemble, patch and publish DOS payload'
  prepare_base_payload
  echo '[bld004] PASSED'

  # Later stages:
  # load_files
  # prepare_payload
  # prepare_archive_manifest
  # prepare_boot_sector
  # build_images
  # publish_images

  echo "Extracted sources: $EXTRACTED_DIR"
  echo "Payload: $PAYLOAD_DIR"

  echo 'BUILD: run completed'
}

# Function: finish_build
# Generate the optional report and clean up before releasing the shared lock.
finish_build () {
  local rc="$1"
  generate_junit_report "$BUILD_LOG" "$BUILD_MK" || true
  exit_function
  release_lock
  exit "$rc"
}

# -----------------------
# Init
# -----------------------

parse_args "$@"
check_tools 7zz xxd patch deark
acquire_lock
check_metadata

mkdir -p "$CACHE_DIR" "$EXTRACTED_DIR" "$PAYLOAD_DIR" "$IMAGE_DIR" "$ARTIFACT_DIR"
: > "$BUILD_LOG"
rm -f "$LOG_DIR/BUILD.JUNIT.XML"
STAGE_DIR="$(mktemp -d "$BUILD_DIR/stage.XXXXXX")"
trap 'finish_build "$?"' EXIT

OUTPUT_DIR="$STAGE_DIR/out"
ARCHIVE_MANIFEST_FILE="$STAGE_DIR/archives.manifest.txt"

# -----------------------
# Main
# -----------------------

# Capture the whole build in one pipeline, keeping the shared build state
# in a single shell and waiting for tee before the EXIT trap runs.
run_build 2>&1 | tee -a "$BUILD_LOG"
