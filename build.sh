#!/usr/bin/env bash
# IBM PC DOS 7.1 distribution builder.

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

# Build option defaults are defined in lib/build/common.sh.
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

  rm -rf "$PAYLOAD_DIR"/*
  mv "$payload"/* "$PAYLOAD_DIR/"
}

# -----------------------
# Init
# -----------------------

parse_args "$@"
check_tools 7zz
check_metadata

mkdir -p "$CACHE_DIR" "$EXTRACTED_DIR" "$PAYLOAD_DIR" "$IMAGE_DIR"
STAGE_DIR="$(mktemp -d "$BUILD_DIR/stage.XXXXXX")"
trap exit_function EXIT

OUTPUT_DIR="$STAGE_DIR/out"
ARCHIVE_MANIFEST_FILE="$STAGE_DIR/archives.manifest.txt"

# -----------------------
# Main
# -----------------------

load_sources
fetch_sources
extract_sources
prepare_base_payload

# Later stages:
# load_files
# prepare_payload
# prepare_archive_manifest
# prepare_boot_sector
# build_images
# publish_images

echo "Extracted sources: $EXTRACTED_DIR"
echo "Payload: $PAYLOAD_DIR"
