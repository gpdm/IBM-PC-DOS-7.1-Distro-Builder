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
BOOT_PAYLOAD="$TEST_DIR/boot-payload"
READBACK_DIR="$TEST_DIR/readback"
LOG_DIR="$PROJECT_DIR/LOGS/TEST"
TEST_LOG="$LOG_DIR/TEST.LOG"
ARTIFACT_DIR="$LOG_DIR/ARTIFACT"

# Common fetch() requires STAGE_DIR for its verified cache transfer.
# This is the fixed test directory, not a separate temporary directory.
STAGE_DIR="$TEST_DIR"
HARNESS_DIR="$PROJECT_DIR/harness"
SOURCES_FILE="$HARNESS_DIR/sources.conf"
FILES_FILE="$HARNESS_DIR/files.conf"
DOS_PAYLOAD_DIR="${DOS_PAYLOAD_DIR:-$BUILD_DIR/payload}"
TEST_TIMEOUT="${TEST_TIMEOUT:-600}"
BOOT_DONOR_IMAGE="${BOOT_DONOR_IMAGE:-$BUILD_DIR/extracted/pcdos2000/IMAGES/PCDOS_1.DSK}"
DOSBOX_BIN="${DOSBOX_BIN:-/Applications/DOSBox-X.app/Contents/MacOS/dosbox-x}"

# Build option defaults are defined in lib/build/common.sh.
# Test the patched builder payload without UPX compression.
UPX_MODE=NO

PINS=()
FILE_ROWS=()

source "$PROJECT_DIR/lib/build/common.sh"

# -----------------------
# Functions
# -----------------------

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

# Function: verify_hdd_image
# Check the image size, partition type and access to formatted volumes.
# Parameters:
# - $1: Image path
# - $2: CHS geometry
# - $3: Filesystem (none, 16 or 32)
verify_hdd_image () {
  local img="$1" chs="$2" fat="$3"
  local cylinders heads sectors type

  IFS=',' read -r cylinders heads sectors <<< "$chs"
  [ -f "$img" ] || die "missing image: ${img##*/}"
  [ "$(bytes "$img")" = "$((cylinders * heads * sectors * 512))" ] || die "wrong image size: ${img##*/}"

  type="$(od -An -tx1 -j 450 -N 1 "$img" | tr -d '[:space:]')"
  case "$fat:$type" in
    none:00) return 0 ;;
    16:04|16:06|16:0e|32:0b|32:0c) ;;
    *) die "unexpected partition type in ${img##*/}: $type" ;;
  esac

  printf 'drive t: file="%s" partition=1\n' "$img" > "$TEST_DIR/mtoolsrc"
  MTOOLSRC="$TEST_DIR/mtoolsrc" mdir t: > /dev/null || die "cannot access image: ${img##*/}"
}

# Function: prepare_hdd_images
# Create disposable blank and formatted HDD images in one DOSBox-X session.
prepare_hdd_images () {
  local log="$LOG_DIR/IMAGES.LOG"
  local tail_pid rc=0

  mkdir -p "$BOOT_PAYLOAD/HARNESS"
  : > "$log"

  echo "Dispatching HDD image creation to DOSBox-X ..."
  echo "HDD image creation log: $log"

  tail -f "$log" &
  tail_pid=$!

  (
    cd "$IMAGE_DIR"
    "$DOSBOX_BIN" -defaultdir "$IMAGE_DIR" -conf "$HARNESS_DIR/test/autoexec-hdinit" > /dev/null 2>&1
  ) || rc=$?

  kill "$tail_pid" 2>/dev/null || true
  wait "$tail_pid" 2>/dev/null || true

  [ "$rc" -eq 0 ] || die "cannot create HDD images: $log"
  grep -Fq 'HDD image creation: run completed' "$log" ||
    die "HDD image creation did not complete: $log"

  echo "Verifying generated HDD images ..."
  [ -s "$BOOT_PAYLOAD/HARNESS/SHUTDOWN.COM" ] || die 'missing DOSBox-X SHUTDOWN.COM'
  verify_hdd_image "$IMAGE_DIR/t0201_HD_FORMAT_TARGET.img" 260,16,63 none
  verify_hdd_image "$IMAGE_DIR/t0211_HD_SYS_TARGET.img" 260,16,63 none
  verify_hdd_image "$IMAGE_DIR/t0301_HD_FORMAT32_TARGET.img" 1023,32,63 none
  verify_hdd_image "$IMAGE_DIR/t0302_HD_FORMAT32_TARGET.img" 1023,32,63 none
  verify_hdd_image "$IMAGE_DIR/HARNESS.IMG" 260,16,63 16
  echo "HDD image verification: PASSED" | tee -a "$log"
}

# Function: prepare_boot_payload
# Build one ordered payload directly from the patched DOS files and test tools.
prepare_boot_payload () {
  local row file component member targets upx

  PAYLOAD_FILES=()
  SUPPORT_FILES=()
  MEMORY_FILES=()

  for row in "${FILE_ROWS[@]}"; do
    IFS='|' read -r file component member targets upx <<< "$row"
    mkdir -p "$BOOT_PAYLOAD/$(dirname "$file")"
    if [ "$component" != dist ]; then
      extract "$component" "${member:-${file##*/}}" "$BOOT_PAYLOAD/$file"
    elif [ "$file" = HARNESS/SHUTDOWN.COM ]; then
      # Already exported directly into the payload by prepare_hdd_images.
      [ -s "$BOOT_PAYLOAD/$file" ] || die "missing file: $file"
    elif [[ "$file" = ASSERTRS/* ]]; then
      cp "$HARNESS_DIR/test/asserters/${file##*/}" "$BOOT_PAYLOAD/$file"
    elif [ "$file" = HARNESS/FDISK.SCR ]; then
      cp "$HARNESS_DIR/test/helpers/FDISK.SCR" "$BOOT_PAYLOAD/$file"
    elif [ "$file" = HARNESS/DISKWIPE.DBG ]; then
      cp "$HARNESS_DIR/test/helpers/diskwipe.dbg" "$BOOT_PAYLOAD/$file"
    elif [ "$file" = HARNESS/RAMTEST.BAT ]; then
      cp "$HARNESS_DIR/test/helpers/${file##*/}" "$BOOT_PAYLOAD/$file"
    else
      [ -s "$DOS_PAYLOAD_DIR/$file" ] || die "missing patched DOS file: $file"
      cp "$DOS_PAYLOAD_DIR/$file" "$BOOT_PAYLOAD/$file"
    fi
    if targets_match "$targets" boot support; then
      PAYLOAD_FILES+=("$file")
    fi
    if targets_match "$targets" support; then
      SUPPORT_FILES+=("$file")
    fi
    if targets_match "$targets" memory; then
      MEMORY_FILES+=("$file")
    fi
  done

  [ "${PAYLOAD_FILES[0]}" = IBMBIO.COM ] &&
    [ "${PAYLOAD_FILES[1]}" = IBMDOS.COM ] &&
    [ "${PAYLOAD_FILES[2]}" = COMMAND.COM ] || die 'wrong IBM boot file order'

  # The first two physical root entries must be the IBM system files.
  copy_payload "$BOOT_PAYLOAD" "$IMAGE_DIR/t0001_BOOT.img" IBMBIO.COM IBMDOS.COM ||
    die 'boot system files do not fit'
  mlabel -i "$IMAGE_DIR/t0001_BOOT.img" ::PCDOS71 ||
    die 'cannot label t0001_BOOT.img'
  copy_payload "$BOOT_PAYLOAD" "$IMAGE_DIR/t0001_BOOT.img" "${PAYLOAD_FILES[@]:2}" ||
    die 'boot floppy payload does not fit'
  mattrib -i "$IMAGE_DIR/t0001_BOOT.img" +h +s +r ::IBMBIO.COM ::IBMDOS.COM
}

# Function: copy_startup_files
# Copy scenario-specific startup files when present, otherwise the common files.
# Reused volumes require explicit overwrite, as before.
copy_startup_files () {
  local scenario="$1" img="$2" overwrite="${3:-no}"
  local file dir

  for file in CONFIG.SYS AUTOEXEC.BAT; do
    dir="$scenario"
    [ -f "$dir/$file" ] || dir="$HARNESS_DIR/DISTFILES"
    [ -f "$dir/$file" ] || die "missing startup file: $file (${scenario##*/})"
    if [ "$overwrite" = yes ]; then
      mcopy -o -i "$img" "$dir/$file" "::$file" ||
        die "cannot copy startup file: $file (${scenario##*/})"
    else
      copy_payload "$dir" "$img" "$file" ||
        die "startup file does not fit: $file (${scenario##*/})"
    fi
  done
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
    copy_startup_files "$HARNESS_DIR/DISTFILES/$scenario" "$IMAGE_DIR/$name"
    copy_payload "$HARNESS_DIR/DISTFILES/$scenario" "$IMAGE_DIR/$name" TEST.MK TEST.BAT ||
      die "scenario files do not fit: $scenario"
  done

  copy_startup_files "$HARNESS_DIR/DISTFILES/t00xx_BOOT/t0001_BOOT" "$IMAGE_DIR/t0001_BOOT.img"
  copy_payload "$HARNESS_DIR/DISTFILES/t00xx_BOOT/t0001_BOOT" "$IMAGE_DIR/t0001_BOOT.img" TEST.MK TEST.BAT ||
    die 'baseline boot files do not fit'
}

# Function: run_dosbox
# Return to the caller even on failure so the guest logs can be collected.
run_dosbox () {
  local conf="$1" pid started="$SECONDS"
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
# Always collect the DOS logs after the emulator has stopped.
run_guest () {
  local id="$1" img="$2" conf="$3" rc=0
  echo "Dispatching $id to DOSBox-X ..." | tee -a "$TEST_LOG"
  run_dosbox "$conf" || rc=$?
  collect_guest_logs "$img" "$id"
  [ "$rc" -eq 0 ] || die "DOSBox-X failed: $id"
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
  local img="$1" kind="$2" file name readback
  name="${img##*/}"
  readback="$READBACK_DIR/${name%.img}"
  mkdir -p "$readback"

  if [ "$kind" = hd ]; then
    printf 'drive t: file="%s" partition=1\n' "$img" > "$TEST_DIR/mtoolsrc"
  fi

  for file in IBMBIO.COM IBMDOS.COM COMMAND.COM; do
    rm -f "$readback/$file"
    if [ "$kind" = hd ]; then
      MTOOLSRC="$TEST_DIR/mtoolsrc" mcopy "t:/$file" "$readback/$file" ||
        die "cannot read back $file from $name"
    else
      mcopy -i "$img" "::$file" "$readback/$file" ||
        die "cannot read back $file from $name"
    fi
    cmp -s "$BOOT_PAYLOAD/$file" "$readback/$file" ||
      die "system file mismatch: $name: $file"
    echo "Readback verified: $name: $file" | tee -a "$TEST_LOG"
  done
}

# Function: verify_partition
# Confirm FDISK created an active FAT16 primary partition and an MBR.
# This is called only once the emulator has shut down after reboot.
verify_partition () {
  local img="$1" type active signature
  type="$(od -An -tx1 -j 450 -N 1 "$img" | tr -d '[:space:]')"
  active="$(od -An -tx1 -j 446 -N 1 "$img" | tr -d '[:space:]')"
  signature="$(od -An -tx1 -j 510 -N 2 "$img" | tr -d '[:space:]')"
  case "$type" in
    04|06|0e) ;;
    *) die "FDISK did not create a FAT16 primary partition: ${img##*/}" ;;
  esac
  [ "$active" = 80 ] && [ "$signature" = 55aa ] ||
    die "FDISK did not create an active bootable MBR: ${img##*/}"
}

# Function: run_floppy_boot
# Verify and boot the actual FORMAT /S or SYS result, without its donor.
run_floppy_boot () {
  local id="$1" scenario="$HARNESS_DIR/DISTFILES/$2"
  local img="$IMAGE_DIR/$3" conf="$4"

  echo "Verifying $id: ${img##*/}" | tee -a "$TEST_LOG"
  verify_system_files "$img" floppy
  copy_payload "$BOOT_PAYLOAD" "$img" "${SUPPORT_FILES[@]}" ||
    die "boot-check tools do not fit: ${img##*/}"
  copy_startup_files "$scenario" "$img"
  copy_payload "$scenario" "$img" TEST.MK TEST.BAT ||
    die "boot-check startup files do not fit: ${img##*/}"
  run_guest "$id" "$img" "$scenario/$conf"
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

# Function: run_hdd_test
# Wipe, reboot, partition, reboot and format; verify the final transfer.
run_hdd_test () {
  local id="$1" scenario="$HARNESS_DIR/DISTFILES/$2"
  local boot="$IMAGE_DIR/$3" disk="$IMAGE_DIR/$4"

  reset_partition_test "$boot" "$id"
  run_guest "$id" "$boot" "$scenario/${id}_dosbox-fdisk.conf"
  check_marker "$boot" PART.OK REBOOTED
  check_marker "$boot" WIPE.TAG WIPED
  verify_partition "$disk"

  printf 'FORMAT\r\n' > "$TEST_DIR/RUNFMT.TAG"
  mcopy -i "$boot" "$TEST_DIR/RUNFMT.TAG" ::RUNFMT.TAG
  run_guest "$id" "$boot" "$scenario/${id}_dosbox-format.conf"
  check_guest_pass "$boot" "$id"
  verify_hdd_image "$disk" 260,16,63 16
  verify_system_files "$disk" hd
  echo "[$id] PASSED" | tee -a "$TEST_LOG"
}

# Function: run_fat32_format
# Wipe, reboot, partition with FDISK32, reboot, format, and validate FAT32.
run_fat32_format () {
  local id="$1" scenario="$HARNESS_DIR/DISTFILES/t03xx_HDD_FAT32/$2"
  local boot="$IMAGE_DIR/${id}_HD_FORMAT32_BOOT.img"
  local disk="$IMAGE_DIR/${id}_HD_FORMAT32_TARGET.img"
  local type signature active

  reset_partition_test "$boot" "$id"
  run_guest "$id" "$boot" "$scenario/${id}_dosbox.conf"
  check_marker "$boot" PART.OK REBOOTED
  check_marker "$boot" WIPE.TAG WIPED

  type="$(od -An -tx1 -j 450 -N 1 "$disk" | tr -d '[:space:]')"
  signature="$(od -An -tx1 -j 510 -N 2 "$disk" | tr -d '[:space:]')"
  active="$(od -An -tx1 -j 446 -N 1 "$disk" | tr -d '[:space:]')"
  case "$type" in
    0b|0c) ;;
    *) die "FDISK32 did not create a FAT32 primary partition: $type" ;;
  esac
  [ "$signature" = 55aa ] || die 'FDISK32 did not create a valid MBR'
  echo "FDISK32 partition type: $type, active flag: $active" | tee -a "$TEST_LOG"

  if [ "$id" = t0302 ]; then
    # The first FORMAT32 must operate on an unformatted partition.
    printf 'drive t: file="%s" partition=1\n' "$disk" > "$TEST_DIR/mtoolsrc"
    if MTOOLSRC="$TEST_DIR/mtoolsrc" mdir t: > /dev/null 2>&1; then
      die "FAT32 target already formatted: ${disk##*/}"
    fi
    echo "Unformatted target verified: ${disk##*/}" | tee -a "$TEST_LOG"
  fi

  printf 'FORMAT\r\n' > "$TEST_DIR/RUNFMT.TAG"
  mcopy -i "$boot" "$TEST_DIR/RUNFMT.TAG" ::RUNFMT.TAG
  run_guest "$id" "$boot" "$scenario/${id}_dosbox.conf"
  check_guest_pass "$boot" "$id"
  verify_hdd_image "$disk" 1023,32,63 32
  if [ "$id" = t0302 ]; then
    verify_system_files "$disk" hd
  fi
  echo "[$id] PASSED" | tee -a "$TEST_LOG"
}

# Function: run_fat32_sys
# Confirm SYS rejects FAT32 without transferring any system files.
run_fat32_sys () {
  local scenario="$HARNESS_DIR/DISTFILES/t03xx_HDD_FAT32/t0311_SYS"
  local boot="$IMAGE_DIR/t0311_HD_SYS_BOOT.img"
  local disk="$IMAGE_DIR/t0301_HD_FORMAT32_TARGET.img"
  local file

  run_guest t0311 "$boot" "$scenario/t0311_dosbox.conf"
  check_guest_pass "$boot" t0311
  verify_hdd_image "$disk" 1023,32,63 32

  for file in IBMBIO.COM IBMDOS.COM COMMAND.COM; do
    if MTOOLSRC="$TEST_DIR/mtoolsrc" mdir -a "t:/$file" > /dev/null 2>&1; then
      die "SYS unexpectedly transferred $file to ${disk##*/}"
    fi
    echo "System file absent as expected: ${disk##*/}: $file" | tee -a "$TEST_LOG"
  done
  echo '[t0311] PASSED' | tee -a "$TEST_LOG"
}

# Function: run_fat32_format_sys
# Transfer the system via FORMAT32 /Q /S and verify the binary readbacks.
run_fat32_format_sys () {
  local scenario="$HARNESS_DIR/DISTFILES/t03xx_HDD_FAT32/t0321_FORMAT32_SYS"
  local boot="$IMAGE_DIR/t0321_HD_FORMAT32_SYS_BOOT.img"
  local disk="$IMAGE_DIR/t0301_HD_FORMAT32_TARGET.img"

  run_guest t0321 "$boot" "$scenario/t0321_dosbox.conf"
  check_guest_pass "$boot" t0321
  verify_hdd_image "$disk" 1023,32,63 32
  verify_system_files "$disk" hd
  echo '[t0321] PASSED' | tee -a "$TEST_LOG"
}

# Function: run_hdd_boot
# Boot the actual HDD transfer result without its donor; inject only test tools.
run_hdd_boot () {
  local id="$1" scenario="$HARNESS_DIR/DISTFILES/$2"
  local disk="$IMAGE_DIR/$3" conf="$4"
  local active a b c d offset volume

  active="$(od -An -tx1 -j 446 -N 1 "$disk" | tr -d '[:space:]')"
  [ "$active" = 80 ] || die "primary partition is not active; cannot boot: ${disk##*/}"

  # mtools accepts disk.img@@byte_offset; use the actual partition LBA.
  read -r a b c d <<< "$(od -An -tu1 -j 454 -N 4 "$disk")"
  offset=$(((a + (b << 8) + (c << 16) + (d << 24)) * 512))
  [ "$offset" -gt 0 ] || die "invalid partition offset: ${disk##*/}"
  volume="$disk@@$offset"
  echo "Booting HDD: ${disk##*/}, partition offset: $offset" | tee -a "$TEST_LOG"

  copy_payload "$BOOT_PAYLOAD" "$volume" "${SUPPORT_FILES[@]}" ||
    die "boot-check tools do not fit: ${disk##*/}"
  copy_startup_files "$scenario" "$volume"
  copy_payload "$scenario" "$volume" TEST.MK TEST.BAT ||
    die "boot-check startup files do not fit: ${disk##*/}"

  run_guest "$id" "$volume" "$scenario/$conf"
  check_guest_pass "$volume" "$id"
  echo "[$id] PASSED" | tee -a "$TEST_LOG"
}


# Function: memory_volume
# Resolve the active FAT16 boot partition of the existing HDD image.
memory_volume () {
  local disk="$1" active a b c d offset
  active="$(od -An -tx1 -j 446 -N 1 "$disk" | tr -d '[:space:]')"
  [ "$active" = 80 ] || die "memory test HDD is not bootable: ${disk##*/}"
  read -r a b c d <<< "$(od -An -tu1 -j 454 -N 4 "$disk")"
  offset=$(((a + (b << 8) + (c << 16) + (d << 24)) * 512))
  [ "$offset" -gt 0 ] || die "invalid partition offset: ${disk##*/}"
  printf '%s@@%s\n' "$disk" "$offset"
}

# Function: prepare_memory_hdd
# Reuse the FAT16 system HDD already verified by t0222.
# Its support tools are present; add the memory tools and actual DOS payload once.
prepare_memory_hdd () {
  local disk="$IMAGE_DIR/t0211_HD_SYS_TARGET.img" volume file
  volume="$(memory_volume "$disk")"
  for file in HIMEM.SYS EMM386.EXE RAMDRIVE.SYS MEM.EXE XCOPY.EXE BACKUP.COM RESTORE.COM DELTREE.EXE; do
    [ -s "$DOS_PAYLOAD_DIR/$file" ] || die "missing memory test DOS file: $file"
  done
  for file in "${MEMORY_FILES[@]}"; do
    mcopy -o -i "$volume" "$BOOT_PAYLOAD/$file" "::$file" ||
      die "cannot copy memory test tool: $file"
  done
  mmd -i "$volume" ::DOS || die 'cannot create C:\DOS on memory test HDD'
  mcopy -s -i "$volume" "$DOS_PAYLOAD_DIR"/* ::DOS/ ||
    die 'cannot copy DOS payload onto memory test HDD'
  mkdir -p "$READBACK_DIR/memory-original"
  mcopy -s -i "$volume" '::DOS/*' "$READBACK_DIR/memory-original/" ||
    die 'cannot read original DOS files'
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
  "$DIFF" -r --ignore-file-name-case "$READBACK_DIR/memory-original" "$readback/restored" ||
    die "RAMDrive restored data differs: $id"
  echo "RAMDrive binary readback verified: $id" | tee -a "$TEST_LOG"
}

# Function: run_memory_test
# Reboot the same FAT16 HDD with fresh startup files and guest test artifacts.
run_memory_test () {
  local id="$1" scenario="$HARNESS_DIR/DISTFILES/t04xx_MEMORY/$2"
  local mode="$3" ram="$4" emm="$5" disk="$IMAGE_DIR/t0211_HD_SYS_TARGET.img" volume dir
  volume="$(memory_volume "$disk")"
  for dir in LOGS/TEST BACKUP RESTORED; do
    if mdir -i "$volume" "::/$dir" > /dev/null 2>&1; then
      echo "Removing previous test artifact: $dir"
      mattrib -i "$volume" -/ -a -r -s "::/$dir" ||
        die "cannot clear previous test artifact attributes: $dir"
      mdeltree -i "$volume" "::/$dir" || die "cannot remove previous test artifact: $dir"
    fi
  done
  copy_startup_files "$scenario" "$volume" yes
  mcopy -o -i "$volume" "$scenario/TEST.MK" "$scenario/TEST.BAT" :: ||
    die "memory test startup files do not fit: $id"
  run_guest "$id" "$volume" "$scenario/${id}_dosbox.conf"
  check_guest_pass "$volume" "$id"
  verify_xms_test "$id" "$mode" "$emm"
  if [ "$ram" = yes ]; then
    verify_ramdrive_readback "$id" "$volume"
  fi
  echo "[$id] PASSED" | tee -a "$TEST_LOG"
}

# Function: run_memory_tests
run_memory_tests () {
  prepare_memory_hdd
  run_memory_test t0401 t0401_HIMEM_LOW LOW no no
  run_memory_test t0402 t0402_HIMEM_HIGH HIGH no no
  run_memory_test t0411 t0411_HIMEM_RAMDRIVE_LOW LOW yes no
  run_memory_test t0412 t0412_HIMEM_RAMDRIVE_HIGH HIGH yes no
  run_memory_test t0421 t0421_HIMEM_EMM386_LOW LOW no yes
  run_memory_test t0422 t0422_HIMEM_EMM386_HIGH HIGH no yes
  run_memory_test t0431 t0431_HIMEM_EMM386_RAMDRIVE_LOW LOW yes yes
  run_memory_test t0432 t0432_HIMEM_EMM386_RAMDRIVE_HIGH HIGH yes yes
}

# Function: run_setver_test
# Reuse the FAT16 system HDD prepared by the memory tests.
run_setver_test () {
  local id=t0501 scenario="$HARNESS_DIR/DISTFILES/t05xx_SETVER/t0501_SETVER"
  local disk="$IMAGE_DIR/t0211_HD_SYS_TARGET.img" volume dir

  volume="$(memory_volume "$disk")"
  for dir in LOGS/TEST BACKUP RESTORED; do
    if mdir -i "$volume" "::/$dir" > /dev/null 2>&1; then
      echo "Removing previous test artifact: $dir"
      mattrib -i "$volume" -/ -a -r -s "::/$dir" ||
        die "cannot clear previous test artifact attributes: $dir"
      mdeltree -i "$volume" "::/$dir" || die "cannot remove previous test artifact: $dir"
    fi
  done
  [ -s "$DOS_PAYLOAD_DIR/SETVER.EXE" ] || die 'missing SETVER test DOS file: SETVER.EXE'
  copy_startup_files "$scenario" "$volume" yes
  mcopy -o -i "$volume" "$scenario/TEST.MK" "$scenario/TEST.BAT" :: ||
    die 'SETVER test startup files do not fit'

  run_guest "$id" "$volume" "$scenario/${id}_dosbox.conf"
  check_guest_pass "$volume" "$id"
  echo "[$id] PASSED" | tee -a "$TEST_LOG"
}

# Function: run_tests
# Execute the test groups in the order defined by harness/test/TEST.MK.
run_tests () {
  run_guest t0001 "$IMAGE_DIR/t0001_BOOT.img" \
    "$HARNESS_DIR/DISTFILES/t00xx_BOOT/t0001_BOOT/t0001_dosbox.conf"
  check_guest_pass "$IMAGE_DIR/t0001_BOOT.img" t0001
  echo '[t0001] PASSED' | tee -a "$TEST_LOG"

  run_guest t0101 "$IMAGE_DIR/t0101_FLOPPY_FORMAT_BOOT.img" \
    "$HARNESS_DIR/DISTFILES/t01xx_FLOPPY/t0101_FORMAT/t0101_dosbox.conf"
  check_guest_pass "$IMAGE_DIR/t0101_FLOPPY_FORMAT_BOOT.img" t0101
  echo '[t0101] PASSED' | tee -a "$TEST_LOG"

  run_guest t0111 "$IMAGE_DIR/t0111_FLOPPY_SYS_BOOT.img" \
    "$HARNESS_DIR/DISTFILES/t01xx_FLOPPY/t0111_SYS/t0111_dosbox.conf"
  check_guest_pass "$IMAGE_DIR/t0111_FLOPPY_SYS_BOOT.img" t0111
  echo '[t0111] PASSED' | tee -a "$TEST_LOG"

  run_floppy_boot t0121 t01xx_FLOPPY/t0121_BOOT_FORMAT \
    t0101_FLOPPY_FORMAT_TARGET.img t0121_dosbox-format.conf
  run_floppy_boot t0122 t01xx_FLOPPY/t0122_BOOT_SYS \
    t0111_FLOPPY_SYS_TARGET.img t0122_dosbox-sys.conf

  run_hdd_test t0201 t02xx_HDD_FAT16/t0201_FORMAT \
    t0201_HD_FORMAT_BOOT.img t0201_HD_FORMAT_TARGET.img
  run_hdd_test t0211 t02xx_HDD_FAT16/t0211_SYS \
    t0211_HD_SYS_BOOT.img t0211_HD_SYS_TARGET.img
  run_hdd_boot t0221 t02xx_HDD_FAT16/t0221_BOOT_FORMAT \
    t0201_HD_FORMAT_TARGET.img t0221_dosbox.conf
  run_hdd_boot t0222 t02xx_HDD_FAT16/t0222_BOOT_SYS \
    t0211_HD_SYS_TARGET.img t0222_dosbox.conf
  run_fat32_format t0301 t0301_FORMAT32
  run_fat32_format t0302 t0302_FORMAT32_SYS
  run_fat32_sys
  run_fat32_format_sys
  run_hdd_boot t0331 t03xx_HDD_FAT32/t0331_BOOT \
    t0301_HD_FORMAT32_TARGET.img t0331_dosbox.conf
  run_hdd_boot t0332 t03xx_HDD_FAT32/t0332_BOOT \
    t0302_HD_FORMAT32_TARGET.img t0332_dosbox.conf
  run_memory_tests
  run_setver_test
  echo 'Test scenarios passed.' | tee -a "$TEST_LOG"
}

# -----------------------
# Init
# -----------------------

parse_args "$@"
check_tools 7zz od mattrib mtype mlabel mdel mdeltree cmp diff sed grep tail "$DOSBOX_BIN"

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
run_tests

# -----------------------
# Previous 3CCFGCLI test implementation (inactive)
# -----------------------
#
# Retained as a reference for gradual integration into the shared framework.
# No legacy code is executed.
#
# set -u
#
# # ---------------------------------------------------------------------------
# # Concurrency lock, shared between build.sh and test.sh.
# #
# # Rebuilding the sources while a test run is executing the previously built
# # binaries produces bogus results. Both scripts therefore serialize on one
# # common lock file. This implementation must stay identical in both scripts.
# # ---------------------------------------------------------------------------
# LOCK_FILE="/tmp/.3CCFG.LOCK"
# LOCK_NOTIFY_INTERVAL=15
# LOCK_HELD=0
# TESTREPORT="harness/testreport.py"
#
# release_lock() {
#     if (( LOCK_HELD == 1 )); then
#         LOCK_HELD=0
#         rm -f "${LOCK_FILE}"
#     fi
#     return 0
# }
#
# acquire_lock() {
#     local waited=0
#     local owner
#
#     while true; do
#         # atomic create, fails if the lock file already exists
#         if ( set -o noclobber; echo "$$ $( basename "$0" ) $( date )" > "${LOCK_FILE}" ) 2>/dev/null; then
#             LOCK_HELD=1
#             trap 'release_lock' EXIT
#             trap 'release_lock; exit 130' INT TERM HUP
#             return 0
#         fi
#
#         # drop a stale lock whose owning process no longer exists
#         owner=$( awk 'NR==1 { print $1 }' "${LOCK_FILE}" 2>/dev/null )
#         if [ -n "${owner}" ] && ! kill -0 "${owner}" 2>/dev/null; then
#             echo "Removing stale lock of no longer running process ${owner} ..."
#             rm -f "${LOCK_FILE}"
#             continue
#         fi
#
#         if (( waited % LOCK_NOTIFY_INTERVAL == 0 )); then
#             echo "A concurrent build/test process is still running, waiting for it to complete ..."
#         fi
#
#         sleep 1
#         waited=$(( waited + 1 ))
#     done
# }
#
# acquire_lock
#
# DOSBOX_BIN=${DOSBOX_BIN:-/Applications/DOSBox-X.app/Contents/MacOS/dosbox-x}
# LOGDIR=${LOGDIR:-./LOGS/TEST}
# TEST_LOG="${LOGDIR}/TEST.LOG"
# TEST_MK="harness/test/TEST.MK"
# ARTIFACT_DIR="${LOGDIR}/ARTIFACT"
# SAVE_MAX_BATCH_LINE=128
# UV=$(command -v uv 2>/dev/null)
#
# # ---------------------------------------------------------------------------
# # Troubleshooting aid: selectively enable/disable individual test steps.
# #
# # Each step defaults to enabled (1). Set the corresponding variable to 0 to
# # skip that step, e.g.: RUN_PIC=0 RUN_PNPBIOS=0 ./test.sh
# #
# # The canonical step order and fail-fast chaining are unaffected by these
# # toggles: skipped steps are simply bypassed, disabled steps do not count
# # towards failure, and a failing enabled step still stops all later steps.
# # ---------------------------------------------------------------------------
# RUN_SMOKE=${RUN_SMOKE:-1}
# RUN_SAVECONFIG=${RUN_SAVECONFIG:-1}
# RUN_HWLIMIT=${RUN_HWLIMIT:-1}
# RUN_PIC=${RUN_PIC:-1}
# RUN_PNPBIOS=${RUN_PNPBIOS:-1}
#
#
# # ensure log directories exist
# [ ! -d "${LOGDIR}" ] && mkdir -p "${LOGDIR}"
# [ ! -d "${ARTIFACT_DIR}" ] && mkdir -p "${ARTIFACT_DIR}"
#
#
# # clear TEST.LOG
# [ -f ${TEST_LOG} ] && rm ${TEST_LOG}
# [ ! -f ${TEST_LOG} ] && touch ${TEST_LOG}
#
#
# # General Smoke Regression Tests
# #
# test_smoke() {
#   echo Dispatching smoke regression tests to DOSBox-X ...
#   "${DOSBOX_BIN}" -defaultdir "$(pwd)" -conf "$( pwd )/harness/test/autoexec-test" > /dev/null 2>&1
#
#   grep -e "Smoke test: run completed" ${TEST_LOG} > /dev/null 2>&1 && return 0 || return 1
# }
#
#
# # Check that the generated RESTORE.BAT file does not exceed the maximum line length limit.
# # This is easier to test with AWK than from plain DOS, as DOS has no built-in way to check line lengths.
# #
# test_saveconfig_line_lengths() {
#   local result
#
#   echo "SAVECONFIG: inspecting RESTORE.BAT file ..." >> "${TEST_LOG}"
#
#   if [ ! -f "${ARTIFACT_DIR}/RESTORE.BAT" ]; then
#     echo "[SAVECONFIG] RESTORE.BAT: file is missing or unreadable" >> "${TEST_LOG}"
#     return 1
#   fi
#
#   echo "[SC0001]: Max ${SAVE_MAX_BATCH_LINE} byte line length for DOS PSP not exceeded" >> "${TEST_LOG}" 
#   result=$(awk '{ if (length > max) max = length } END { print max }' "${ARTIFACT_DIR}/RESTORE.BAT")
#
#   if [ "$result" -gt "$SAVE_MAX_BATCH_LINE" ]; then
#     echo "[SC0001] FAILED (max length exceed: ${result} chars found)" >> "${TEST_LOG}"
#     return 1
#   else
#     echo "[SC0001] PASSED" >> "${TEST_LOG}"
#   fi
#
#   echo "SAVECONFIG: run completed" >> "${TEST_LOG}"
# }
#
#
# # This is an artificial test to verify that the 3CCFGCLI is capable of
# # running with a limited amount of memory.
# # It does no additional assertions than that.
# #
# test_hwlimits() {
#   local template="harness/test/autoexec-testhwl.template"
#
#   echo "Running Hardware Limit test ..." >> "${TEST_LOG}"
#
#   # clear old logs - if any ...
#   find "${ARTIFACT_DIR}" -maxdepth 1 -type f -name 'HWL*.LOG' -exec rm -f {} \;
#
#   for memkb in 64 128 256; do
#     local conf
#     local log
#     conf=$(mktemp "autoexec-testhwl-${memkb}.XXXXXX")
#     log="${ARTIFACT_DIR}/HWL${memkb}.LOG"
#
#     echo "Dispatching resource test with ${memkb} KB memory limit to DOSBox-X ..." >> "${TEST_LOG}"
#     echo "[HWL${memkb}] 8086/8088 with ${memkb} KB memory limit" >> "${TEST_LOG}"
#     sed "s:__MEMKB__:${memkb}:g" "${template}" > "${conf}"
#     "${DOSBOX_BIN}" -defaultdir "$(pwd)" -conf "${conf}" > /dev/null 2>&1
#     rm -f "$conf"
#
#     grep -q "HWLIMIT PASS memsizekb=${memkb}" "$log" > /dev/null 2>&1
#     if [ $? -eq 0 ]; then
#       echo "[HWL${memkb}] PASSED" >> "${TEST_LOG}"
#       continue
#     fi
#
#     # implicit + silent fail if no PASS found.
#     # mimic behaviour of TEST.MK/Borland MAKE;
#     # which silently & prematurerly bails on non-zero exit code
#     return 1
#   done
#
#   echo "Hardware Limit test: run completed" >> "${TEST_LOG}"
# }
#
#
#
# # This test verifies that 3CCFGCLI can handle single-PIC configurations.
# # On a true 8086/8088 system with the original PC/XT bus, there would be
# # only one PIC available, thus limitting the allowed IRQ values.
# #
# test_pic() {
#   local conf
#   conf=$(mktemp "autoexec-test-pic.XXXXXX")
#   local template="harness/test/autoexec-test"
#
#   echo "Running PC Interrupt Controller tests ..." >> "${TEST_LOG}"
#
#   # clear old logs - if any ...
#   find "${ARTIFACT_DIR}" -maxdepth 1 -type f -name 'PIC*.LOG' -exec rm -f {} \;
#
#   sed -e "s:CALL TEST:CALL TEST PIC_GATE:g;" -e $'/\\[dosbox\\]/a\\\nenable slave pic = false\\\nenable pc nmi mask = true\\\n' "${template}" > "${conf}"
#   echo "Dispatching tests to DOSBox-X ..." >> "${TEST_LOG}"
#   "${DOSBOX_BIN}" -defaultdir "$(pwd)" -conf "${conf}" > /dev/null 2>&1
#   # FIXME check return code for imminent fail
#   rm -f "$conf"
#
#
#   if grep -q '^\[t9101\] PASSED' "${TEST_LOG}" &&
#      grep -q '^\[t9102\] PASSED' "${TEST_LOG}" &&
#      grep -q '^\[t9103\] PASSED' "${TEST_LOG}"; then
#     echo "PC Interrupt Controller tests: run completed" >> "${TEST_LOG}"
#     return 0
#   fi
#
#   return 1
# }
#
# # This test verifies behaviour with an ISA PnP BIOS actually present.
# # The normal smoke regression intentionally runs with isapnpbios = false
# # (see autoexec-test); PNP_BIOS_GATE runs separately with isapnpbios = true
# # and provides complementary coverage for host dependent PnP behaviour.
# #
# test_pnp_bios() {
#   local conf
#   conf=$(mktemp "autoexec-test-pnp-bios.XXXXXX")
#   local template="harness/test/autoexec-test"
#
#   echo "Running PnP BIOS tests ..." >> "${TEST_LOG}"
#
#   # Clear only artifacts owned by the PnP BIOS group.
#   find "${ARTIFACT_DIR}" -maxdepth 1 -type f -name 'T20*.LOG' -exec rm -f {} \;
#
#   sed -e "s:CALL TEST:CALL TEST PNP_BIOS_GATE:g;" -e "s:isapnpbios = false:isapnpbios = true:g" "${template}" > "${conf}"
#   echo "Dispatching tests to DOSBox-X ..." >> "${TEST_LOG}"
#   "${DOSBOX_BIN}" -defaultdir "$(pwd)" -conf "${conf}" > /dev/null 2>&1
#   rm -f "$conf"
#
#   if grep -q '^\[t9201\] PASSED' "${TEST_LOG}" &&
#      grep -q '^\[t9202\] PASSED' "${TEST_LOG}" &&
#      grep -q '^\[t9203\] PASSED' "${TEST_LOG}" &&
#      grep -q '^\[t9204\] PASSED' "${TEST_LOG}"; then
#     echo "PnP BIOS tests: run completed" >> "${TEST_LOG}"
#     return 0
#   fi
#
#   return 1
# }
#
#
# # formats a step's summary status: SKIPPED if disabled via its RUN_*
# # toggle, otherwise SUCCESS/FAILED based on the step's fail flag(s).
# step_status() {
#   local enabled="$1"
#   shift
#   local fail_sum=0
#   local f
#
#   if [ "${enabled}" != "1" ]; then
#     echo SKIPPED
#     return 0
#   fi
#
#   for f in "$@"; do
#     fail_sum=$(( fail_sum + f ))
#   done
#
#   (( fail_sum == 0 )) && echo SUCCESS || echo FAILED
# }
#
#
# # Agent doesn't like if there's no output for prolonged time.
# # Let's simply tail the log continuosly to the terminal
# tail -f ${TEST_LOG} &
# TAIL_PID=$!
#
#
# # Runs a single test step unless it was disabled via its RUN_* toggle.
# # A skipped step returns success (0) so the fail-fast chain below keeps
# # moving on to the next step; it does not count as a pass or a failure.
# #
# run_step() {
#   local enabled="$1"
#   local fn="$2"
#
#   if [ "${enabled}" != "1" ]; then
#     echo "${fn}: SKIPPED (disabled via troubleshooting toggle)" >> "${TEST_LOG}"
#     return 0
#   fi
#
#   "${fn}"
# }
#
# # run tests in sequence
# # chaining only on successful assertion of previous tests
# #
# run_step "${RUN_SMOKE}" test_smoke &&
#   run_step "${RUN_SAVECONFIG}" test_saveconfig_line_lengths &&
#   run_step "${RUN_HWLIMIT}" test_hwlimits &&
#   run_step "${RUN_PIC}" test_pic &&
#   run_step "${RUN_PNPBIOS}" test_pnp_bios
#
# # render junit xml file if uv is available
# #
# if [ -n "$UV" ]; then
#     echo "Rendering test results as JUnit XML ..." >> "${TEST_LOG}"
#
#     uv run "$TESTREPORT" -f ${TEST_LOG} -m ${TEST_MK} >> "${TEST_LOG}"
# else
# cat <<EOF | tee >> "${TEST_LOG}"
# NOTICE: uv is not currently installed, JUnit rendering not available.
#         Please install uv to run the testreport.py script for JUnit rendering.
# EOF
# fi
#
#
# # kill tail running in background
# kill -INT ${TAIL_PID} 2>&1 >/dev/null
#
#
# # test summary
# #
# # assume fail by default, and only clear the fail flags if the tests pass.
# SMOKE_FAIL=1
# SAVECONFIG_FAIL=1
# PIC_FAIL=1
# HWLIMIT_FAIL=1
# PNP_BIOS_FAIL=1
#
# # run completed usually means success, but there may be exceptions
# grep -q '^Smoke test: run completed' "${TEST_LOG}" && SMOKE_FAIL=0
# grep -q '^SAVECONFIG: run completed' "${TEST_LOG}" && SAVECONFIG_FAIL=0
# grep -q '^Hardware Limit test: run completed' "${TEST_LOG}" && HWLIMIT_FAIL=0
# grep -q '^PC Interrupt Controller tests: run completed' "${TEST_LOG}" && PIC_FAIL=0
# grep -q '^PnP BIOS tests: run completed' "${TEST_LOG}" && PNP_BIOS_FAIL=0
#
# # steps disabled via a RUN_* troubleshooting toggle were never run, so they
# # must not count as failures towards the overall result or exit code.
# [ "${RUN_SMOKE}" != "1" ] && SMOKE_FAIL=0
# [ "${RUN_SAVECONFIG}" != "1" ] && SAVECONFIG_FAIL=0
# [ "${RUN_HWLIMIT}" != "1" ] && HWLIMIT_FAIL=0
# [ "${RUN_PIC}" != "1" ] && PIC_FAIL=0
# [ "${RUN_PNPBIOS}" != "1" ] && PNP_BIOS_FAIL=0
#
# # Check defined vs. executed tests per test group. A missing pass marker means
# # that a test failed or the group stopped before completing.
# if [ "${RUN_SMOKE}" = "1" ]; then
#   SMOKE_TESTS_DEFINED=$(grep -Ec '^t[0-8][0-9]{3}:' "$TEST_MK")
#   SMOKE_TESTS_PASSED=$(grep -Ec '\[t[0-8][0-9]{3}\][[:space:]]PASSED' "$TEST_LOG")
#   SMOKE_TESTS_FAILED=$(( SMOKE_TESTS_DEFINED != SMOKE_TESTS_PASSED ))
# else
#   SMOKE_TESTS_DEFINED=0
#   SMOKE_TESTS_PASSED=0
#   SMOKE_TESTS_FAILED=0
# fi
#
# if [ "${RUN_PIC}" = "1" ]; then
#   PIC_TESTS_DEFINED=$(grep -Ec '^t91[0-9]{2}:' "$TEST_MK")
#   PIC_TESTS_PASSED=$(grep -Ec '\[t91[0-9]{2}\][[:space:]]PASSED' "$TEST_LOG")
#   PIC_TESTS_FAILED=$(( PIC_TESTS_DEFINED != PIC_TESTS_PASSED ))
# else
#   PIC_TESTS_DEFINED=0
#   PIC_TESTS_PASSED=0
#   PIC_TESTS_FAILED=0
# fi
#
# if [ "${RUN_PNPBIOS}" = "1" ]; then
#   PNP_BIOS_TESTS_DEFINED=$(grep -Ec '^t92[0-9]{2}:' "$TEST_MK")
#   PNP_BIOS_TESTS_PASSED=$(grep -Ec '\[t92[0-9]{2}\][[:space:]]PASSED' "$TEST_LOG")
#   PNP_BIOS_TESTS_FAILED=$(( PNP_BIOS_TESTS_DEFINED != PNP_BIOS_TESTS_PASSED ))
# else
#   PNP_BIOS_TESTS_DEFINED=0
#   PNP_BIOS_TESTS_PASSED=0
#   PNP_BIOS_TESTS_FAILED=0
# fi
#
# cat <<EOF | tee >> "${TEST_LOG}"
#
# Test summary
# ============
# Smoke Test                   : $( step_status "${RUN_SMOKE}" "${SMOKE_FAIL}" "${SMOKE_TESTS_FAILED}" )
#     Defined Tests            : ${SMOKE_TESTS_DEFINED}
#     Executed Tests           : ${SMOKE_TESTS_PASSED}
#     Failed Tests             : $( [ "${RUN_SMOKE}" != "1" ] && echo N/A || { (( SMOKE_TESTS_FAILED == 0 )) && echo NONE || echo YES; } )
# SAVECONFIG Test              : $( step_status "${RUN_SAVECONFIG}" "${SAVECONFIG_FAIL}" )
# Hardware Limit Test          : $( step_status "${RUN_HWLIMIT}" "${HWLIMIT_FAIL}" )
# PC Interrupt Controller Test : $( step_status "${RUN_PIC}" "${PIC_FAIL}" "${PIC_TESTS_FAILED}" )
#     Defined Tests            : ${PIC_TESTS_DEFINED}
#     Executed Tests           : ${PIC_TESTS_PASSED}
#     Failed Tests             : $( [ "${RUN_PIC}" != "1" ] && echo N/A || { (( PIC_TESTS_FAILED == 0 )) && echo NONE || echo YES; } )
# PnP BIOS Test                : $( step_status "${RUN_PNPBIOS}" "${PNP_BIOS_FAIL}" "${PNP_BIOS_TESTS_FAILED}" )
#     Defined Tests            : ${PNP_BIOS_TESTS_DEFINED}
#     Executed Tests           : ${PNP_BIOS_TESTS_PASSED}
#     Failed Tests             : $( [ "${RUN_PNPBIOS}" != "1" ] && echo N/A || { (( PNP_BIOS_TESTS_FAILED == 0 )) && echo NONE || echo YES; } )
#
# Overall result        : $( (( SMOKE_FAIL + SAVECONFIG_FAIL + PIC_FAIL + HWLIMIT_FAIL + PNP_BIOS_FAIL + SMOKE_TESTS_FAILED + PIC_TESTS_FAILED + PNP_BIOS_TESTS_FAILED > 0 )) && echo FAIL || echo PASS )
#
# EOF
#
# # emmit return code based on assertions of the individual tests.
# #
# exit $(( SMOKE_FAIL + SAVECONFIG_FAIL + PIC_FAIL + HWLIMIT_FAIL + PNP_BIOS_FAIL + SMOKE_TESTS_FAILED + PIC_TESTS_FAILED + PNP_BIOS_TESTS_FAILED > 0 ))
