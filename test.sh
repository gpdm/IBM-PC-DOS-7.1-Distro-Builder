#!/usr/bin/env bash
# IBM PC DOS 7.1 distribution test framework.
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
export LC_ALL=C

VERSION="0.2"
RESERVE=32768
PROJECT_NAME="PCDOS71"
PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
BUILD_DIR="$PROJECT_DIR/BUILD"
CACHE_DIR="$BUILD_DIR/cache"
TEST_DIR="$BUILD_DIR/test"
IMAGE_DIR="$TEST_DIR/images"
LAST_RUN="$TEST_DIR/LASTRUN"
BOOT_PAYLOAD="$TEST_DIR/boot-payload"
READBACK_DIR="$TEST_DIR/readback"
LOG_DIR="$PROJECT_DIR/LOGS/TEST"
TEST_LOG="$LOG_DIR/TEST.LOG"
ARTIFACT_DIR="$LOG_DIR/ARTIFACT"

# Common fetch() requires STAGE_DIR for its verified cache transfer.
# This is the fixed test directory, not a separate temporary directory.
STAGE_DIR="$TEST_DIR"
HARNESS_DIR="$PROJECT_DIR/harness"
TEST_MK="$HARNESS_DIR/test/TEST.MK"
SOURCES_FILE="$HARNESS_DIR/sources.conf"
FILES_FILE="$HARNESS_DIR/files.conf"
TESTS_FILE="$HARNESS_DIR/tests.conf"
DOS_PAYLOAD_DIR="${DOS_PAYLOAD_DIR:-$BUILD_DIR/payload}"
WINDOWS_PAYLOAD_DIR="$BUILD_DIR/extracted/w311inst"
TEST_TIMEOUT="${TEST_TIMEOUT:-600}"
BOOT_DONOR_IMAGE="${BOOT_DONOR_IMAGE:-$BUILD_DIR/extracted/pcdos2000/IMAGES/PCDOS_1.DSK}"
DOSBOX_BIN="${DOSBOX_BIN:-/Applications/DOSBox-X.app/Contents/MacOS/dosbox-x}"

# Build option defaults are defined in lib/build/common.sh.
# Test the patched builder payload without UPX compression.
UPX_MODE=NO

PINS=()
FILE_ROWS=()
TEST_ROWS=()
TEST_ORDER=""
SELECTED_TESTS=""
INTERACTIVE_TEST=""
INSPECT_MODE=no
MEMORY_HDD_PREPARED=no

source "$PROJECT_DIR/lib/build/common.sh"

# -----------------------
# Functions
# -----------------------

# Function: usage
# Show the test-specific option alongside the common options.
usage () {
  cat <<'USAGE'
Usage: ./test.sh [--interactive tXXXX] [--refresh | --no-refresh]
                 [--clean-metadata | --no-clean-metadata]
       ./test.sh --inspect
       ./test.sh --version
       ./test.sh --help

  --interactive tXXXX  Run only the selected test and its precursors.
                       Precursors run automatically; the selected test runs interactively.
  --inspect            Boot the last dispatched test without preparation or automatic tests.
  --refresh            Download all source archives again without asking.
  --no-refresh         Reuse verified cached archives; download missing or invalid ones.
  --clean-metadata     Delete macOS metadata files without asking.
  --no-clean-metadata  Abort if macOS metadata files are found.
  --version            Display the test framework version.
  --help               Display this help.
USAGE
}

# Function: parse_test_args
# Extract the project-specific interactive option; retain the common parser.
parse_test_args () {
  local common_args=()

  while [ "$#" -gt 0 ]; do
    case "$1" in
      --interactive)
        [ -z "$INTERACTIVE_TEST" ] || die 'duplicate --interactive option'
        [ "$#" -ge 2 ] || die '--interactive requires a test ID'
        [[ "$2" =~ ^t[0-9]{4}$ ]] || die "invalid test ID: $2"
        INTERACTIVE_TEST="$2"
        shift
        ;;
      --inspect)
        [ "$INSPECT_MODE" = no ] || die 'duplicate --inspect option'
        INSPECT_MODE=yes
        ;;
      *) common_args+=("$1") ;;
    esac
    shift
  done

  [ "$INSPECT_MODE" = no ] || [ -z "$INTERACTIVE_TEST" ] ||
    die '--inspect and --interactive are mutually exclusive'
  parse_args ${common_args[@]+"${common_args[@]}"}
}

# Function: register_case
# Collect the existing runner order without executing the tests.
register_case () {
  TEST_ORDER="$TEST_ORDER $1"
}

# Function: load_tests
# Load the precursor table and require its order to match the test runners.
# Dependencies must refer to earlier entries, so cycles are not possible.
load_tests () {
  local line id precursors dep known=""
  local deps=()

  [ -f "$TESTS_FILE" ] || die "missing test table: $TESTS_FILE"
  run_tests register_case

  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%$'\r'}"
    case "$line" in
      ''|\#*) continue ;;
    esac

    [[ "$line" == *"|"* && "${line#*|}" != *"|"* ]] || die "invalid test row: $line"
    IFS='|' read -r id precursors <<< "$line"
    [[ "$id" =~ ^t[0-9]{4}$ ]] || die "invalid test ID: $id"
    case "$known " in
      *" $id "*) die "duplicate test ID: $id" ;;
    esac

    if [ -n "$precursors" ]; then
      [[ "$precursors" =~ ^t[0-9]{4}(,t[0-9]{4})*$ ]] || die "invalid precursors: $line"
      IFS=, read -r -a deps <<< "$precursors"
      for dep in "${deps[@]}"; do
        case "$known " in
          *" $dep "*) ;;
          *) die "unknown or out-of-order precursor: $id requires $dep" ;;
        esac
      done
    fi

    TEST_ROWS+=("$line")
    known="$known $id"
  done < "$TESTS_FILE"

  [ "$known" = "$TEST_ORDER" ] || die 'test table does not match the registered test order'
}

# Function: test_selected
test_selected () {
  case "$SELECTED_TESTS " in
    *" $1 "*) return 0 ;;
    *) return 1 ;;
  esac
}

# Function: select_tests
# Resolve transitive precursors in reverse order; execute in normal order.
select_tests () {
  local i row id precursors dep
  local deps=()

  if [ -z "$INTERACTIVE_TEST" ]; then
    SELECTED_TESTS="$TEST_ORDER"
    return
  fi

  case "$TEST_ORDER " in
    *" $INTERACTIVE_TEST "*) ;;
    *) die "unknown test case: $INTERACTIVE_TEST" ;;
  esac
  SELECTED_TESTS=" $INTERACTIVE_TEST"

  for ((i=${#TEST_ROWS[@]}-1; i>=0; i--)); do
    IFS='|' read -r id precursors <<< "${TEST_ROWS[i]}"
    if test_selected "$id" && [ -n "$precursors" ]; then
      IFS=, read -r -a deps <<< "$precursors"
      for dep in "${deps[@]}"; do
        if ! test_selected "$dep"; then
          SELECTED_TESTS="$SELECTED_TESTS $dep"
        fi
      done
    fi
  done

  printf 'Interactive test plan:'
  for row in "${TEST_ROWS[@]}"; do
    IFS='|' read -r id _ <<< "$row"
    if test_selected "$id"; then
      printf ' %s' "$id"
    fi
  done
  printf '\n'
}

# Function: run_case
# Keep explicitly disabled tests visible to the existing JUnit reporter.
run_case () {
  local id="$1" runner="$2"
  shift 2

  if test_selected "$id"; then
    "$runner" "$id" "$@"
  else
    echo "[$id] DISABLED" | tee -a "$TEST_LOG"
  fi
}

# Function: prepare_floppy_images
# Create the boot floppy and the FORMAT /S and SYS test targets.
prepare_floppy_images () {
  local magic offset=0 lo hi

  [ -f "$BOOT_DONOR_IMAGE" ] || die "missing PC DOS 2000 boot disk: $BOOT_DONOR_IMAGE"

  magic="$(od -An -tx1 -N 2 "$BOOT_DONOR_IMAGE" | tr -d '[:space:]')"

  case "$magic" in
    aa58|aa59)
      read -r lo hi <<< "$(od -An -tu1 -j 38 -N 2 "$BOOT_DONOR_IMAGE")"
      offset=$((lo + hi * 256))
      [ "$offset" -ne 0 ] || offset=512
      echo "IBM DSKF image detected, boot sector at offset $offset"
      ;;
    aa5a)
      die 'compressed IBM DSKF images are not supported'
      ;;
  esac

  echo "Extract FAT12 boot sector from ${BOOT_DONOR_IMAGE##*/}"

  dd if="$BOOT_DONOR_IMAGE" of="$TEST_DIR/boot.bin" \
    bs=1 skip="$offset" count=512 2>/dev/null ||
    die 'cannot extract FAT12 boot sector'

  [ "$(bytes "$TEST_DIR/boot.bin")" = 512 ] ||
    die 'invalid FAT12 boot sector size'

  [ "$(od -An -tx1 -j 510 -N 2 "$TEST_DIR/boot.bin" | tr -d '[:space:]')" = 55aa ] ||
    die 'invalid FAT12 boot sector signature'

  # The IBM boot sector requires IBMBIO.COM and IBMDOS.COM as the
  # first two physical root directory entries. Set the label later.
  mformat -i "$IMAGE_DIR/t0001_BOOT.img" -C -f 1440 -B "$TEST_DIR/boot.bin" :: ||
    die 'cannot format t0001_BOOT.img'

  dd if=/dev/zero of="$IMAGE_DIR/t0101_FLOPPY_FORMAT_TARGET.img" \
    bs=1024 count=1440 2>/dev/null

  [ "$(bytes "$IMAGE_DIR/t0101_FLOPPY_FORMAT_TARGET.img")" = 1474560 ] ||
    die 'wrong image size: t0101_FLOPPY_FORMAT_TARGET.img'

  make_image "$IMAGE_DIR/t0111_FLOPPY_SYS_TARGET.img" 1440 TEST no
}

# Function: read_mbr
# Read the first primary partition entry and classify its partition type.
# Outputs: MBR_ACTIVE, MBR_TYPE, MBR_SIGNATURE, MBR_OFFSET, MBR_KIND.
read_mbr () {
  local disk="$1" a b c d

  MBR_ACTIVE="$(od -An -tx1 -j 446 -N 1 "$disk" | tr -d '[:space:]')"
  MBR_TYPE="$(od -An -tx1 -j 450 -N 1 "$disk" | tr -d '[:space:]')"
  MBR_SIGNATURE="$(od -An -tx1 -j 510 -N 2 "$disk" | tr -d '[:space:]')"
  read -r a b c d <<< "$(od -An -tu1 -j 454 -N 4 "$disk")"
  MBR_OFFSET=$(((a + (b << 8) + (c << 16) + (d << 24)) * 512))

  case "$MBR_TYPE" in
    00) MBR_KIND=none ;;
    04|06|0e) MBR_KIND=16 ;;
    0b|0c) MBR_KIND=32 ;;
    *) MBR_KIND=unknown ;;
  esac
}

# Function: read_fat_type
# Determine the FAT type from the BPB data cluster count.
# Parameters:
# - $1: Image path
# - $2: Partition byte offset
read_fat_type () {
  local img="$1" offset="$2" raw
  local bpb=()
  local bps spc reserved fats root_entries total_sectors fat_sectors
  local root_sectors data_sectors clusters

  raw="$(od -An -v -tu1 -j "$((offset + 11))" -N 29 "$img")" || return 1
  [ -n "$raw" ] || return 1
  read -r -a bpb <<< "${raw//$'\n'/ }"
  [ "${#bpb[@]}" -eq 29 ] || return 1

  # Decode the little-endian BPB fields, starting at byte 11.
  bps=$((bpb[0] + (bpb[1] << 8)))
  spc=${bpb[2]}
  reserved=$((bpb[3] + (bpb[4] << 8)))
  fats=${bpb[5]}
  root_entries=$((bpb[6] + (bpb[7] << 8)))
  total_sectors=$((bpb[8] + (bpb[9] << 8)))
  fat_sectors=$((bpb[11] + (bpb[12] << 8)))

  if [ "$total_sectors" -eq 0 ]; then
    total_sectors=$((bpb[21] + (bpb[22] << 8) + (bpb[23] << 16) + (bpb[24] << 24)))
  fi
  if [ "$fat_sectors" -eq 0 ]; then
    fat_sectors=$((bpb[25] + (bpb[26] << 8) + (bpb[27] << 16) + (bpb[28] << 24)))
  fi

  case "$bps" in
    512|1024|2048|4096) ;;
    *) return 1 ;;
  esac
  case "$spc" in
    1|2|4|8|16|32|64|128) ;;
    *) return 1 ;;
  esac
  [ "$reserved" -gt 0 ] && [ "$fats" -gt 0 ] &&
    [ "$total_sectors" -gt 0 ] && [ "$fat_sectors" -gt 0 ] || return 1

  root_sectors=$(((root_entries * 32 + bps - 1) / bps))
  data_sectors=$((total_sectors - reserved - fats * fat_sectors - root_sectors))
  [ "$data_sectors" -ge "$spc" ] || return 1
  clusters=$((data_sectors / spc))

  if [ "$clusters" -lt 4085 ]; then
    echo 12
  elif [ "$clusters" -lt 65525 ]; then
    echo 16
  else
    echo 32
  fi
}

# Function: verify_hdd_image
# Check image size, partition type, actual FAT type and access to formatted volumes.
# Parameters:
# - $1: Image path
# - $2: CHS geometry
# - $3: Filesystem (none, 16 or 32)
verify_hdd_image () {
  local img="$1" chs="$2" fat="$3"
  local cylinders heads sectors actual_fat volume

  IFS=',' read -r cylinders heads sectors <<< "$chs"
  [ -f "$img" ] || die "missing image: ${img##*/}"
  [ "$(bytes "$img")" = "$((cylinders * heads * sectors * 512))" ] || die "wrong image size: ${img##*/}"

  read_mbr "$img"
  [ "$MBR_KIND" = "$fat" ] ||
    die "unexpected partition type in ${img##*/}: $MBR_TYPE"
  [ "$fat" != none ] || return 0

  actual_fat="$(read_fat_type "$img" "$MBR_OFFSET")" ||
    die "cannot determine FAT type: ${img##*/}"
  [ "$actual_fat" = "$fat" ] ||
    die "unexpected filesystem in ${img##*/}: FAT${actual_fat}, expected FAT${fat}"

  volume="$(partition_volume "$img" no)"
  mdir -i "$volume" ::/ > /dev/null || die "cannot access image: ${img##*/}"
}

# Function: prepare_hdd_images
# Create disposable blank and formatted HDD images in one DOSBox-X session.
prepare_hdd_images () {
  local log="$TEST_LOG"
  local tail_pid rc=0

  echo "Dispatching HDD image creation to DOSBox-X ..."
  echo "HDD image creation log: $log"

  tail -f "$log" &
  tail_pid=$!

  run_dosbox "$HARNESS_DIR/test/autoexec-hdinit" || rc=$?

  kill "$tail_pid" 2>/dev/null || true
  wait "$tail_pid" 2>/dev/null || true

  [ "$rc" -eq 0 ] || die "cannot create HDD images: $log"
  grep -Fq 'HDD image creation: run completed' "$log" ||
    die "HDD image creation did not complete: $log"

  echo "Verifying generated HDD images ..."
  verify_hdd_image "$IMAGE_DIR/t0201_HD_FORMAT_TARGET.img" 260,16,63 none
  verify_hdd_image "$IMAGE_DIR/t0211_HD_SYS_TARGET.img" 260,16,63 none
  verify_hdd_image "$IMAGE_DIR/t0301_HD_FORMAT32_TARGET.img" 1023,32,63 none
  verify_hdd_image "$IMAGE_DIR/t0302_HD_FORMAT32_TARGET.img" 1023,32,63 none
  verify_hdd_image "$IMAGE_DIR/HARNESS.IMG" 260,16,63 16
  echo "HDD image verification: PASSED" | tee -a "$log"
}

# Function: copy_distfile
# Resolve local test payload files using the project-specific source layout.
copy_distfile () {
  local file="$1" out="$2" source

  case "$file" in
    ASSERTRS/*)
      source="$HARNESS_DIR/test/asserters/${file##*/}"
      ;;
    HARNESS/*)
      source="$HARNESS_DIR/test/helpers/${file##*/}"
      ;;
    *)
      source="$DOS_PAYLOAD_DIR/$file"
      ;;
  esac

  [ -s "$source" ] || die "missing file: $source"
  cp "$source" "$out"
}

# Function: prepare_boot_payload
# Build one ordered payload directly from the patched DOS files and test tools.
prepare_boot_payload () {
  local -a boot_files

  prepare_payload "$BOOT_PAYLOAD" 1440 boot support memory

  select_payload_files boot support
  boot_files=("${SELECTED_FILES[@]}")

  select_payload_files support
  SUPPORT_FILES=("${SELECTED_FILES[@]}")

  select_payload_files memory
  MEMORY_FILES=("${SELECTED_FILES[@]}")

  [ "${boot_files[0]}" = IBMBIO.COM ] &&
    [ "${boot_files[1]}" = IBMDOS.COM ] &&
    [ "${boot_files[2]}" = COMMAND.COM ] ||
    die 'wrong IBM boot file order'

  # The first two physical root entries must be the IBM system files.
  copy_payload "$BOOT_PAYLOAD" "$IMAGE_DIR/t0001_BOOT.img" IBMBIO.COM IBMDOS.COM ||
    die 'boot system files do not fit'
  mlabel -i "$IMAGE_DIR/t0001_BOOT.img" ::PCDOS71 ||
    die 'cannot label t0001_BOOT.img'
  copy_payload "$BOOT_PAYLOAD" "$IMAGE_DIR/t0001_BOOT.img" "${boot_files[@]:2}" ||
    die 'boot floppy payload does not fit'
  mattrib -i "$IMAGE_DIR/t0001_BOOT.img" +h +s +r ::IBMBIO.COM ::IBMDOS.COM
}

# Function: interactive_autoexec
# Read AUTOEXEC.BAT from stdin and generate the interactive or inspect variant.
# Replace the previous interactive header and shutdown section on repeated inspection.
interactive_autoexec () {
  local id="$1" session="$2"

  printf '%s\r\n' "@SET INTERACTIVE_TEST=$id"

  awk -v session="$session" '
    { sub(/\r$/, "") }
    /^@SET INTERACTIVE_TEST=/ { next }
    /^:REBOOT[[:space:]]*$/ { exit }
    session == "INSPECT" && /^CALL TEST\.BAT[[:space:]]*$/ { next }
    { printf "%s\r\n", $0 }
  ' || return 1

  printf '%s\r\n' ':REBOOT' \
    "ECHO Test $id is running in $session MODE, automatic shutdown is disabled." \
    'ECHO.' \
    'ECHO ... run "TEST.BAT" to run tests' \
    'ECHO ... check logs in %BOOT_DRIVE%\LOGS' \
    'ECHO ... run "FDAPM POWEROFF" to exit when done' \
    'ECHO.' \
    "PROMPT [$session MODE] \$P\$G" \
    ':END'
}

# Function: copy_scenario_files
# Copy scenario-specific files when present, otherwise the common files.
# TEST.MK must always come from the scenario.
# The optional PAYLOAD directory mirrors the guest filesystem.
# Reused volumes require explicit overwrite, as before.
copy_scenario_files () {
  local scenario="$1" img="$2" overwrite="${3:-no}"
  local file dir id="${scenario##*/}"
  id="${id%%_*}"

  for file in CONFIG.SYS AUTOEXEC.BAT TEST.BAT TEST.MK; do
    dir="$scenario"
    if [ "$file" != TEST.MK ] && [ ! -f "$dir/$file" ]; then
      dir="$HARNESS_DIR/DISTFILES"
    fi
    [ -f "$dir/$file" ] || die "missing scenario file: $file (${scenario##*/})"
    if [ "$file" = AUTOEXEC.BAT ] && [ "$INTERACTIVE_TEST" = "$id" ]; then
      interactive_autoexec "$id" INTERACTIVE < "$dir/$file" | mcopy -o -i "$img" - "::$file" ||
        die "cannot copy interactive scenario file: $file ($id)"
    elif [ "$overwrite" = yes ]; then
      mcopy -o -i "$img" "$dir/$file" "::$file" ||
        die "cannot copy scenario file: $file (${scenario##*/})"
    else
      copy_payload "$dir" "$img" "$file" ||
        die "scenario file does not fit: $file (${scenario##*/})"
    fi
  done

  if [ -d "$scenario/PAYLOAD" ]; then
    mcopy -o -s -i "$img" "$scenario/PAYLOAD"/* ::/ ||
      die "cannot copy scenario payload: $id"
  fi
}

# Function: prepare_images
# Create test images directly in their final directory.
prepare_images () {
  local scenario name
  echo "Preparing floppy images..."
  prepare_floppy_images

  echo "Preparing hard disk images..."
  prepare_hdd_images

  echo "Preparing boot payload..."
  prepare_boot_payload

  for scenario in t01xx_FLOPPY/t0101_FORMAT t01xx_FLOPPY/t0111_SYS \
                  t02xx_HDD_FAT16/t0201_FORMAT t02xx_HDD_FAT16/t0211_SYS \
                  t03xx_HDD_FAT32/t0301_FORMAT32 t03xx_HDD_FAT32/t0302_FORMAT32_SYS \
                  t03xx_HDD_FAT32/t0311_SYS \
                  t03xx_HDD_FAT32/t0321_FORMAT32_SYS; do
    case "$scenario" in
      t01xx_FLOPPY/t0101_FORMAT) name=t0101_FLOPPY_FORMAT_BOOT.img ;;
      t01xx_FLOPPY/t0111_SYS)    name=t0111_FLOPPY_SYS_BOOT.img ;;
      t02xx_HDD_FAT16/t0201_FORMAT) name=t0201_HD_FORMAT_BOOT.img ;;
      t02xx_HDD_FAT16/t0211_SYS)    name=t0211_HD_SYS_BOOT.img ;;
      t03xx_HDD_FAT32/t0301_FORMAT32) name=t0301_HD_FORMAT32_BOOT.img ;;
      t03xx_HDD_FAT32/t0302_FORMAT32_SYS) name=t0302_HD_FORMAT32_BOOT.img ;;
      t03xx_HDD_FAT32/t0311_SYS) name=t0311_HD_SYS_BOOT.img ;;
      t03xx_HDD_FAT32/t0321_FORMAT32_SYS) name=t0321_HD_FORMAT32_SYS_BOOT.img ;;
    esac

    cp "$IMAGE_DIR/t0001_BOOT.img" "$IMAGE_DIR/$name"
    copy_scenario_files "$HARNESS_DIR/DISTFILES/$scenario" "$IMAGE_DIR/$name"
  done

  copy_scenario_files "$HARNESS_DIR/DISTFILES/t00xx_BOOT/t0001_BOOT" "$IMAGE_DIR/t0001_BOOT.img"
}

# Function: run_dosbox
# Return to the caller even on failure so the guest logs can be collected.
run_dosbox () {
  local conf="$1" pid started="$SECONDS"

  if [ -n "$INTERACTIVE_TEST" ] && [ "$INTERACTIVE_TEST" = "${2:-}" ]; then
    echo "Use F5 or F8 during boot to bypass or step through the guest startup."
    (
      cd "$IMAGE_DIR"
      exec "$DOSBOX_BIN" -defaultdir "$IMAGE_DIR" -conf "$conf" \
        -set "cpu turbo=false" -set "cpu turbo stop on key=false" -set "cycles=10000"
    )
    return $?
  fi

  (
    cd "$IMAGE_DIR"
    exec "$DOSBOX_BIN" -defaultdir "$IMAGE_DIR" -conf "$conf" > /dev/null 2>&1
  ) &
  pid=$!
  while kill -0 "$pid" 2>/dev/null; do
    if [ "$((SECONDS - started))" -ge "$TEST_TIMEOUT" ]; then
      kill "$pid" 2>/dev/null || true
      wait "$pid" 2>/dev/null || true
      echo "ERROR: DOSBox-X timeout: $conf"
      return 1
    fi
    sleep 1
  done
  wait "$pid"
}

# Function: collect_guest_logs
# Aggregate DOS test summaries and retain the individual artifact log.
# The host emits the final PASSED marker only after all host checks succeed.
collect_guest_logs () {
  local img="$1" id="$2" artifact
  artifact="$(printf '%s.LOG' "$id" | tr '[:lower:]' '[:upper:]')"

  if ! mtype -i "$img" "::/LOGS/TEST/TEST.LOG" 2>/dev/null |
       tr -d '\r' |
       sed "/^\[$id\][[:space:]]*PASSED[[:space:]]*$/d" |
       tee -a "$TEST_LOG"; then
    echo "No guest test log available: ${img##*/}" | tee -a "$TEST_LOG"
  fi

  if mdir -i "$img" "::/LOGS/TEST/ARTIFACT/$artifact" > /dev/null 2>&1; then
    mtype -i "$img" "::/LOGS/TEST/ARTIFACT/$artifact" > "$ARTIFACT_DIR/$artifact" ||
      die "cannot collect artifact: $artifact"
  fi
}

# Function: run_guest
# Use the scenario-specific DOSBox configuration when present, otherwise the common file.
# Collect DOS logs after a test; inspection leaves the host results unchanged.
run_guest () {
  local id="$1" img="$2" scenario="$3" rc=0
  local conf="$scenario/dosbox.conf" autoexec

  [ -d "$scenario" ] || die "missing scenario: $scenario"
  if [ ! -f "$conf" ]; then
    conf="$HARNESS_DIR/DISTFILES/dosbox.conf"
  fi
  [ -f "$conf" ] || die "missing DOSBox-X configuration: $conf"

  if [ "$INSPECT_MODE" = yes ]; then
    echo "Inspecting $id: ${img##*/}"
    # Complete the read before opening the same image for writing.
    autoexec="$(mtype -i "$img" ::AUTOEXEC.BAT)" ||
      die "cannot read AUTOEXEC.BAT: $img"
    printf '%s\n' "$autoexec" | interactive_autoexec "$id" INSPECT |
      mcopy -o -i "$img" - ::AUTOEXEC.BAT ||
      die "cannot copy inspect AUTOEXEC.BAT: $img"
  else
    echo "Dispatching $id to DOSBox-X ..." | tee -a "$TEST_LOG"
    printf '%s|%s|%s\n' "$id" "${img##*/}" "${scenario#"$HARNESS_DIR/DISTFILES/"}" > "$LAST_RUN"
  fi

  run_dosbox "$conf" "$id" || rc=$?
  [ "$INSPECT_MODE" = yes ] || collect_guest_logs "$img" "$id"
  [ "$rc" -eq 0 ] || die "DOSBox-X failed: $id"
}

# Function: inspect_last_test
# Boot the last dispatched guest in place without preparing media or running tests.
inspect_last_test () {
  local img scenario

  [ -s "$LAST_RUN" ] || die 'no previous test available for inspection'
  IFS='|' read -r INTERACTIVE_TEST img scenario < "$LAST_RUN" ||
    die 'cannot read last test state'
  [[ "$INTERACTIVE_TEST" =~ ^t[0-9]{4}$ ]] && [ -n "$img" ] && [ -n "$scenario" ] ||
    die 'invalid last test state'

  img="$IMAGE_DIR/$img"
  [ -f "${img%%@@*}" ] || die "missing test image: ${img%%@@*}"

  run_guest "$INTERACTIVE_TEST" "$img" "$HARNESS_DIR/DISTFILES/$scenario"
}

# Function: check_guest_pass
# Require the original TEST.MK PASSED marker from the guest.
check_guest_pass () {
  local img="$1" id="$2"
  mtype -i "$img" "::/LOGS/TEST/TEST.LOG" |
    tr -d '\r' |
    grep -E "^\[$id\][[:space:]]+PASSED[[:space:]]*$" > /dev/null ||
    die "test did not pass: $id (${img##*/})"
}

# Function: check_marker
# Only a fresh, explicit guest result counts as success.
check_marker () {
  local img="$1" name="$2" expected="$3" result
  result="$(mtype -i "$img" "::$name" | tr -d '\r\n')" ||
    die "missing $name in ${img##*/}"
  [ "$result" = "$expected" ] || die "${img##*/}: $name = $result"
}

# Function: verify_system_files
# Keep each image's binary readbacks in its own directory.
verify_system_files () {
  local img="$1" kind="$2" file name readback volume="$1"
  name="${img##*/}"
  readback="$READBACK_DIR/${name%.img}"
  mkdir -p "$readback"

  if [ "$kind" = hd ]; then
    volume="$(partition_volume "$img" no)"
  fi

  for file in IBMBIO.COM IBMDOS.COM COMMAND.COM; do
    rm -f "$readback/$file"
    mcopy -i "$volume" "::$file" "$readback/$file" ||
      die "cannot read back $file from $name"
    cmp -s "$BOOT_PAYLOAD/$file" "$readback/$file" ||
      die "system file mismatch: $name: $file"
    echo "Readback verified: $name: $file" | tee -a "$TEST_LOG"
  done
}

# Function: verify_partition
# Confirm the expected primary partition and MBR signature after FDISK.
# Require the active flag only when requested by the test.
verify_partition () {
  local disk="$1" fat="$2" require_active="$3"

  read_mbr "$disk"

  [ "$MBR_KIND" = "$fat" ] ||
    die "unexpected partition type in ${disk##*/}: $MBR_TYPE"

  [ "$MBR_SIGNATURE" = 55aa ] ||
    die "invalid MBR signature: ${disk##*/}"

  if [ "$require_active" = yes ]; then
    [ "$MBR_ACTIVE" = 80 ] ||
      die "primary partition is not active: ${disk##*/}"
  fi
}

# Function: run_floppy_test
# Run the donor floppy and verify the transfer target when present.
run_floppy_test () {
  local id="$1" boot="$IMAGE_DIR/$2" scenario="$HARNESS_DIR/DISTFILES/$3"

  run_guest "$id" "$boot" "$scenario"
  check_guest_pass "$boot" "$id"
  if [ -n "${4:-}" ]; then
    verify_system_files "$IMAGE_DIR/$4" floppy
  fi
  echo "[$id] PASSED" | tee -a "$TEST_LOG"
}

# Function: run_floppy_boot
# Verify and boot the actual FORMAT /S or SYS result, without its donor.
run_floppy_boot () {
  local id="$1" scenario="$HARNESS_DIR/DISTFILES/$2"
  local img="$IMAGE_DIR/$3"

  echo "Verifying $id: ${img##*/}" | tee -a "$TEST_LOG"
  copy_payload "$BOOT_PAYLOAD" "$img" "${SUPPORT_FILES[@]}" ||
    die "boot-check tools do not fit: ${img##*/}"
  copy_scenario_files "$scenario" "$img"
  run_guest "$id" "$img" "$scenario"
  check_guest_pass "$img" "$id"
  echo "[$id] PASSED" | tee -a "$TEST_LOG"
}

# Function: reset_partition_test
# Clear previous phase markers and results once, before the first guest boot.
reset_partition_test () {
  local boot="$1" id="$2" artifact file
  artifact="$(printf '%s.LOG' "$id" | tr '[:lower:]' '[:upper:]')"
  for file in WIPE.TAG PART.TAG PART.OK RUNFMT.TAG LOGS/TEST/TEST.LOG "LOGS/TEST/ARTIFACT/$artifact"; do
    if mdir -a -i "$boot" "::/$file" > /dev/null 2>&1; then
      mattrib -i "$boot" -a -h -r -s "::/$file" ||
        die "cannot clear previous test artifact attributes: $file"
      mdel -i "$boot" "::/$file" || die "cannot remove previous test artifact: $file"
    fi
  done
  rm -f "$ARTIFACT_DIR/$artifact"
}

# Function: run_partition_phase
# Reset guest state, run partitioning and verify the reboot checkpoints.
run_partition_phase () {
  local id="$1" boot="$2" scenario="$3"

  reset_partition_test "$boot" "$id"
  run_guest "$id" "$boot" "$scenario"
  check_marker "$boot" PART.OK REBOOTED
  check_marker "$boot" WIPE.TAG WIPED
}

# Function: run_format_phase
# Select the format phase and verify the guest result.
run_format_phase () {
  local id="$1" boot="$2" scenario="$3"

  printf 'FORMAT\r\n' | mcopy -i "$boot" - ::RUNFMT.TAG
  run_guest "$id" "$boot" "$scenario"
  check_guest_pass "$boot" "$id"
}

# Function: run_fat16_format
# Wipe, reboot, partition with FDISK, reboot, format and verify the system transfer.
run_fat16_format () {
  local id="$1" scenario="$HARNESS_DIR/DISTFILES/$2"
  local boot="$IMAGE_DIR/$3" disk="$IMAGE_DIR/$4"

  run_partition_phase "$id" "$boot" "$scenario"
  verify_partition "$disk" 16 yes

  run_format_phase "$id" "$boot" "$scenario"
  verify_hdd_image "$disk" 260,16,63 16
  verify_system_files "$disk" hd
  echo "[$id] PASSED" | tee -a "$TEST_LOG"
}

# Function: run_fat32_format
# Wipe, reboot, partition with FDISK32, reboot, format, and validate FAT32.
run_fat32_format () {
  local id="$1" scenario="$HARNESS_DIR/DISTFILES/t03xx_HDD_FAT32/$2"
  local boot="$IMAGE_DIR/${id}_HD_FORMAT32_BOOT.img"
  local disk="$IMAGE_DIR/${id}_HD_FORMAT32_TARGET.img" volume

  run_partition_phase "$id" "$boot" "$scenario"

  verify_partition "$disk" 32 no
  echo "FDISK32 partition type: $MBR_TYPE, active flag: $MBR_ACTIVE" | tee -a "$TEST_LOG"

  if [ "$id" = t0302 ]; then
    # The first FORMAT32 must operate on an unformatted partition.
    volume="$(partition_volume "$disk" no)"
    if mdir -i "$volume" ::/ > /dev/null 2>&1; then
      die "FAT32 target already formatted: ${disk##*/}"
    fi
    echo "Unformatted target verified: ${disk##*/}" | tee -a "$TEST_LOG"
  fi

  run_format_phase "$id" "$boot" "$scenario"
  verify_hdd_image "$disk" 1023,32,63 32
  if [ "$id" = t0302 ]; then
    verify_system_files "$disk" hd
  fi
  echo "[$id] PASSED" | tee -a "$TEST_LOG"
}

# Function: run_fat32_sys
# Confirm SYS rejects FAT32 without transferring any system files.
run_fat32_sys () {
  local id="$1" scenario="$HARNESS_DIR/DISTFILES/t03xx_HDD_FAT32/t0311_SYS"
  local boot="$IMAGE_DIR/t0311_HD_SYS_BOOT.img"
  local disk="$IMAGE_DIR/t0301_HD_FORMAT32_TARGET.img"
  local file volume

  run_guest "$id" "$boot" "$scenario"
  check_guest_pass "$boot" "$id"
  verify_hdd_image "$disk" 1023,32,63 32
  volume="$(partition_volume "$disk" no)"

  for file in IBMBIO.COM IBMDOS.COM COMMAND.COM; do
    if mdir -a -i "$volume" "::$file" > /dev/null 2>&1; then
      die "SYS unexpectedly transferred $file to ${disk##*/}"
    fi
    echo "System file absent as expected: ${disk##*/}: $file" | tee -a "$TEST_LOG"
  done
  echo "[$id] PASSED" | tee -a "$TEST_LOG"
}

# Function: run_fat32_format_sys
# Transfer the system via FORMAT32 /Q /S and verify the binary readbacks.
run_fat32_format_sys () {
  local id="$1" scenario="$HARNESS_DIR/DISTFILES/t03xx_HDD_FAT32/t0321_FORMAT32_SYS"
  local boot="$IMAGE_DIR/t0321_HD_FORMAT32_SYS_BOOT.img"
  local disk="$IMAGE_DIR/t0301_HD_FORMAT32_TARGET.img"

  run_guest "$id" "$boot" "$scenario"
  check_guest_pass "$boot" "$id"
  verify_hdd_image "$disk" 1023,32,63 32
  verify_system_files "$disk" hd
  echo "[$id] PASSED" | tee -a "$TEST_LOG"
}

# Function: run_hdd_boot
# Boot the actual HDD transfer result without its donor; inject only test tools before boot.
# After the boot check, install the DOS payload for subsequent tests.
run_hdd_boot () {
  local id="$1" scenario="$HARNESS_DIR/DISTFILES/$2"
  local disk="$IMAGE_DIR/$3"
  local volume

  volume="$(partition_volume "$disk")"
  echo "Booting HDD: ${disk##*/}, partition offset: ${volume##*@@}" | tee -a "$TEST_LOG"

  copy_payload "$BOOT_PAYLOAD" "$volume" "${SUPPORT_FILES[@]}" ||
    die "boot-check tools do not fit: ${disk##*/}"
  copy_scenario_files "$scenario" "$volume"

  run_guest "$id" "$volume" "$scenario"
  check_guest_pass "$volume" "$id"

  mmd -i "$volume" ::DOS || die "cannot create DOS directory: ${disk##*/}"
  mcopy -s -i "$volume" "$DOS_PAYLOAD_DIR"/* ::DOS/ ||
    die "cannot copy DOS payload: ${disk##*/}"
  mcopy -i "$volume" "$DOS_PAYLOAD_DIR/WINA20.386" ::WINA20.386 ||
    die "cannot copy WINA20.386: ${disk##*/}"
    
  echo "[$id] PASSED" | tee -a "$TEST_LOG"
}


# Function: partition_volume
# Resolve the first partition as an mtools disk.img@@byte_offset volume.
# Require an active partition by default; filesystem checks may pass no.
partition_volume () {
  local disk="$1" require_active="${2:-yes}"

  read_mbr "$disk"

  if [ "$require_active" = yes ]; then
    [ "$MBR_ACTIVE" = 80 ] ||
      die "primary partition is not active: ${disk##*/}"
  fi

  [ "$MBR_OFFSET" -gt 0 ] ||
    die "invalid partition offset: ${disk##*/}"

  printf '%s@@%s\n' "$disk" "$MBR_OFFSET"
}

# Function: prepare_memory_hdd
# Reuse the FAT16 system HDD already verified by t0222.
# The support tools and DOS payload are present; add only the memory tools.
prepare_memory_hdd () {
  local disk="$IMAGE_DIR/t0211_HD_SYS_TARGET.img" volume file
  volume="$(partition_volume "$disk")"
  for file in HIMEM.SYS EMM386.EXE RAMDRIVE.SYS MEM.EXE XCOPY.EXE BACKUP.COM RESTORE.COM DELTREE.EXE; do
    [ -s "$DOS_PAYLOAD_DIR/$file" ] || die "missing memory test DOS file: $file"
  done
  for file in "${MEMORY_FILES[@]}"; do
    mcopy -o -i "$volume" "$BOOT_PAYLOAD/$file" "::$file" ||
      die "cannot copy memory test tool: $file"
  done
}

# Function: verify_xms_test
# TEST.MK asserts the fixed text in the guest. DOS FIND cannot match numerical
# fields or the exact HMA error exception with regular expressions.
verify_xms_test () {
  local id="$1" mode="$2" emm="$3" log="$ARTIFACT_DIR/$(printf '%s.LOG' "$1" | tr '[:lower:]' '[:upper:]')"
  [ -s "$log" ] || die "missing XMS test artifact: $id"
  grep -Eq '^[[:space:]]*[1-9][0-9]* Kb Free Found and Allocated' "$log" || die "no XMS memory allocated: $id"
  grep -Eq '^[[:space:]]*[1-9][0-9]* handle\(s\) allocated' "$log" || die "no XMS handles allocated: $id"
  if [ "$emm" = yes ]; then
    grep -Eq 'Largest free upper memory block[[:space:]]+[1-9][0-9,]*' "$log" ||
      die "no upper memory available: $id"
  fi
  if [ "$mode" = HIGH ]; then
    grep -Eiq '^Could not Get HMA, Error Code[[:space:]]+(ff)?91[[:space:]]*$' "$log" ||
      die "XMS test did not confirm HMA is occupied: $id"
    if grep -Ei 'Error Code' "$log" |
       grep -Eiv '^Could not Get HMA, Error Code[[:space:]]+(ff)?91[[:space:]]*$'; then
      die "unexpected Microsoft XMS test failure: $id"
    fi
  fi
}

# Function: verify_ramdrive_readback
# Check the complete tree, not merely file counts or a backup exit code.
verify_ramdrive_readback () {
  local id="$1" volume="$2" readback="$READBACK_DIR/$1"
  mkdir -p "$readback/restored"
  mcopy -s -i "$volume" '::RESTORED/*' "$readback/restored/" ||
    die "cannot read restored DOS files: $id"
  "$DIFF" -r --ignore-file-name-case \
    -x '.gitignore' \
    -x '.DS_Store' \
    -x '._*' \
    "$DOS_PAYLOAD_DIR" "$readback/restored" ||
    die "RAMDrive restored data differs: $id"    
  echo "RAMDrive binary readback verified: $id" | tee -a "$TEST_LOG"
}

# Function: reset_guest_logs
# Clear the previous guest logs on the reused test volume.
reset_guest_logs () {
  local volume="$1" dir=LOGS/TEST

  if mdir -i "$volume" "::/$dir" > /dev/null 2>&1; then
    echo "Removing previous test artifact: $dir"
    mattrib -i "$volume" -/ -a -r -s "::/$dir" ||
      die "cannot clear previous test artifact attributes: $dir"
    mdeltree -i "$volume" "::/$dir" || die "cannot remove previous test artifact: $dir"
  fi
}

# Function: run_memory_test
# Reboot the same FAT16 HDD with fresh startup files and guest test artifacts.
run_memory_test () {
  local id="$1" scenario="$HARNESS_DIR/DISTFILES/t04xx_MEMORY/$2"
  local config="$scenario/CONFIG.SYS" mode=LOW ram=no emm=no
  local disk="$IMAGE_DIR/t0211_HD_SYS_TARGET.img" volume

  if grep -qi '^DOS=HIGH' "$config"; then
    mode=HIGH
  fi
  if grep -Eiq '^DEVICE=.*\\RAMDRIVE\.SYS' "$config"; then
    ram=yes
  fi
  if grep -Eiq '^DEVICE=.*\\EMM386\.EXE' "$config"; then
    emm=yes
  fi

  if [ "$MEMORY_HDD_PREPARED" = no ]; then
    prepare_memory_hdd
    MEMORY_HDD_PREPARED=yes
  fi

  volume="$(partition_volume "$disk")"
  reset_guest_logs "$volume"
  copy_scenario_files "$scenario" "$volume" yes
  run_guest "$id" "$volume" "$scenario"
  check_guest_pass "$volume" "$id"
  verify_xms_test "$id" "$mode" "$emm"
  if [ "$ram" = yes ]; then
    verify_ramdrive_readback "$id" "$volume"
  fi
  echo "[$id] PASSED" | tee -a "$TEST_LOG"
}

# Function: run_memory_tests
run_memory_tests () {
  local action="$1"

  "$action" t0401 run_memory_test t0401_HIMEM_LOW
  "$action" t0402 run_memory_test t0402_HIMEM_HIGH
  "$action" t0411 run_memory_test t0411_HIMEM_RAMDRIVE_LOW
  "$action" t0412 run_memory_test t0412_HIMEM_RAMDRIVE_HIGH
  "$action" t0421 run_memory_test t0421_HIMEM_EMM386_LOW
  "$action" t0422 run_memory_test t0422_HIMEM_EMM386_HIGH
  "$action" t0431 run_memory_test t0431_HIMEM_EMM386_RAMDRIVE_LOW
  "$action" t0432 run_memory_test t0432_HIMEM_EMM386_RAMDRIVE_HIGH
}

# Function: run_setver_test
# Reuse the FAT16 system HDD prepared by t0222.
run_setver_test () {
  local id="$1" scenario="$HARNESS_DIR/DISTFILES/t05xx_SETVER/t0501_SETVER"
  local disk="$IMAGE_DIR/t0211_HD_SYS_TARGET.img" volume

  volume="$(partition_volume "$disk")"
  reset_guest_logs "$volume"
  [ -s "$DOS_PAYLOAD_DIR/SETVER.EXE" ] || die 'missing SETVER test DOS file: SETVER.EXE'
  copy_scenario_files "$scenario" "$volume" yes

  run_guest "$id" "$volume" "$scenario"
  check_guest_pass "$volume" "$id"
  echo "[$id] PASSED" | tee -a "$TEST_LOG"
}

# Function: run_windows_install
# Reuse the FAT16 system HDD prepared by t0222 and install Windows 3.11.
run_windows_install () {
  local id="$1" scenario="$HARNESS_DIR/DISTFILES/t10xx_WINDOWS/t1001_INSTALL"
  local disk="$IMAGE_DIR/t0211_HD_SYS_TARGET.img" volume file

  [ -d "$WINDOWS_PAYLOAD_DIR" ] || die "missing Windows setup payload: $WINDOWS_PAYLOAD_DIR (run build.sh first)"
  [ -s "$DOS_PAYLOAD_DIR/HIMEM.SYS" ] || die 'missing Windows test DOS file: HIMEM.SYS'

  volume="$(partition_volume "$disk")"
  reset_guest_logs "$volume"

  mmd -i "$volume" ::WINSETUP || die "cannot create Windows setup directory: ${disk##*/}"
  mcopy -s -i "$volume" "$WINDOWS_PAYLOAD_DIR"/* ::WINSETUP/ ||
    die "cannot copy Windows setup payload: ${disk##*/}"
  mdir -i "$volume" ::WINSETUP/SETUP.EXE > /dev/null ||
    die 'missing Windows SETUP.EXE in setup payload'
  copy_scenario_files "$scenario" "$volume" yes

  run_guest "$id" "$volume" "$scenario"
  check_guest_pass "$volume" "$id"

  # Require installed files, not merely a return from the Setup program.
  for file in WIN.COM WIN.INI SYSTEM.INI WINMATIC.SHH SYSTEM/KRNL386.EXE SYSTEM/USER.EXE SYSTEM/GDI.EXE; do
    mdir -a -i "$volume" "::WINDOWS/$file" > /dev/null ||
      die "missing installed Windows file: $file"
    echo "Windows file verified: $file" | tee -a "$TEST_LOG"
  done

  echo "[$id] PASSED" | tee -a "$TEST_LOG"
}

# Function: run_windows_start
# Boot the installed Windows system, then return to DOS.
run_windows_start () {
  local id="$1" scenario="$HARNESS_DIR/DISTFILES/t10xx_WINDOWS/t1002_START"
  local disk="$IMAGE_DIR/t0211_HD_SYS_TARGET.img" volume
  local runexit

  volume="$(partition_volume "$disk")"
  mdir -i "$volume" ::WINDOWS/WIN.COM > /dev/null ||
    die 'missing Windows startup test file: WIN.COM'
  reset_guest_logs "$volume"
  copy_scenario_files "$scenario" "$volume" yes

  # RunExit ships as a standalone EXE rather than an archive.
  runexit="$(archive_name runexit)" || die 'missing RunExit source'
  mcopy -o -i "$volume" "$CACHE_DIR/$runexit" ::HARNESS/RUNEXIT.EXE ||
    die 'cannot copy RunExit'

  run_guest "$id" "$volume" "$scenario"
  check_guest_pass "$volume" "$id"
  echo "[$id] PASSED" | tee -a "$TEST_LOG"
}

# Function: run_windows_benchmark
# Reuse the Windows HDD prepared by t1001 and boot-tested by t1002.
run_windows_benchmark () {
  local id="$1" scenario="$HARNESS_DIR/DISTFILES/t10xx_WINDOWS/t1003_WINBENCH"
  local disk="$IMAGE_DIR/t0211_HD_SYS_TARGET.img" volume
  local winbench95="$TEST_DIR/winbench95" wincmd="$TEST_DIR/wincmd"

  volume="$(partition_volume "$disk")"
  reset_guest_logs "$volume"
  copy_scenario_files "$scenario" "$volume" yes

  extract_archive winbench95 "$winbench95"
  [ -s "$winbench95/SETUP.EXE" ] || die 'missing WinBench 95 SETUP.EXE'
  [ -s "$winbench95/WB95.EX_" ] || die 'missing WinBench 95 program file'
  mmd -i "$volume" ::WB95INST || die 'cannot create WinBench 95 setup directory'
  mcopy -s -i "$volume" "$winbench95"/* ::WB95INST/ ||
    die 'cannot copy WinBench 95 setup payload'

  extract_archive wincmd "$wincmd"
  [ -s "$wincmd/WINCMD.EXE" ] || die 'missing WinCmd executable'
  mmd -i "$volume" ::WINCMD || die 'cannot create WinCmd directory'
  mcopy -s -i "$volume" "$wincmd"/* ::WINCMD/ ||
    die 'cannot copy WinCmd payload'

  run_guest "$id" "$volume" "$scenario"
  check_guest_pass "$volume" "$id"
  echo "[$id] PASSED" | tee -a "$TEST_LOG"
}

# Function: finish_tests
# Generate the report while holding the lock, preserving the test exit code.
finish_tests () {
  local rc="$1"
  generate_junit_report "$TEST_LOG" "$TEST_MK" || true
  release_lock
  exit "$rc"
}

# Function: run_tests
# Use the same ordered runner list to register cases and to execute them.
run_tests () {
  local action="${1:-run_case}"

  "$action" t0001 run_floppy_test t0001_BOOT.img t00xx_BOOT/t0001_BOOT
  "$action" t0101 run_floppy_test t0101_FLOPPY_FORMAT_BOOT.img \
    t01xx_FLOPPY/t0101_FORMAT t0101_FLOPPY_FORMAT_TARGET.img
  "$action" t0111 run_floppy_test t0111_FLOPPY_SYS_BOOT.img \
    t01xx_FLOPPY/t0111_SYS t0111_FLOPPY_SYS_TARGET.img

  "$action" t0121 run_floppy_boot t01xx_FLOPPY/t0121_BOOT_FORMAT \
    t0101_FLOPPY_FORMAT_TARGET.img
  "$action" t0122 run_floppy_boot t01xx_FLOPPY/t0122_BOOT_SYS \
    t0111_FLOPPY_SYS_TARGET.img

  "$action" t0201 run_fat16_format t02xx_HDD_FAT16/t0201_FORMAT \
    t0201_HD_FORMAT_BOOT.img t0201_HD_FORMAT_TARGET.img
  "$action" t0211 run_fat16_format t02xx_HDD_FAT16/t0211_SYS \
    t0211_HD_SYS_BOOT.img t0211_HD_SYS_TARGET.img
  "$action" t0221 run_hdd_boot t02xx_HDD_FAT16/t0221_BOOT_FORMAT \
    t0201_HD_FORMAT_TARGET.img
  "$action" t0222 run_hdd_boot t02xx_HDD_FAT16/t0222_BOOT_SYS \
    t0211_HD_SYS_TARGET.img
  "$action" t0301 run_fat32_format t0301_FORMAT32
  "$action" t0302 run_fat32_format t0302_FORMAT32_SYS
  "$action" t0311 run_fat32_sys
  "$action" t0321 run_fat32_format_sys
  "$action" t0331 run_hdd_boot t03xx_HDD_FAT32/t0331_BOOT \
    t0301_HD_FORMAT32_TARGET.img
  "$action" t0332 run_hdd_boot t03xx_HDD_FAT32/t0332_BOOT \
    t0302_HD_FORMAT32_TARGET.img
  run_memory_tests "$action"
  "$action" t0501 run_setver_test
  "$action" t1001 run_windows_install
  "$action" t1002 run_windows_start
  "$action" t1003 run_windows_benchmark
}

# -----------------------
# Init
# -----------------------

parse_test_args "$@"
if [ "$INSPECT_MODE" = yes ]; then
  check_tools mtype "$DOSBOX_BIN"
  acquire_lock
  inspect_last_test
  exit 0
fi

load_tests
select_tests
check_tools od mattrib mtype mlabel mdel mdeltree cmp diff sed grep tail "$DOSBOX_BIN"
acquire_lock

case "$TEST_TIMEOUT" in
  ''|*[!0-9]*|0*) die 'TEST_TIMEOUT must be a positive number of seconds' ;;
esac
[ -d "$DOS_PAYLOAD_DIR" ] || die "missing DOS payload: $DOS_PAYLOAD_DIR (run build.sh first)"
check_metadata

# Every test run starts with fresh test media and logs.
# Preserve tracked log directories, .gitignore files and the CI HOST.LOG.
# Do not remove BUILD/payload or the download cache.
mkdir -p "$CACHE_DIR" "$IMAGE_DIR" "$BOOT_PAYLOAD" "$READBACK_DIR" "$ARTIFACT_DIR"
find "$TEST_DIR" -type f ! -name '.gitignore' -delete
find "$ARTIFACT_DIR" -maxdepth 1 -type f -name '*.LOG' -exec rm -f {} +
: > "$TEST_LOG"
rm -f "$LOG_DIR/TEST.JUNIT.XML"

# -----------------------
# Main
# -----------------------

load_sources
load_files boot support memory
fetch_sources
prepare_images

echo "Test images: $IMAGE_DIR"
trap 'finish_tests "$?"' EXIT
run_tests

if [ -n "$INTERACTIVE_TEST" ]; then
  echo "Interactive test $INTERACTIVE_TEST passed." | tee -a "$TEST_LOG"
else
  echo 'Test scenarios passed.' | tee -a "$TEST_LOG"
fi
