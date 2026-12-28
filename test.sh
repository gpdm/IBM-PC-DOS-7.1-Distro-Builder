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
HARNESS_DIR="$PROJECT_DIR/harness"
SOURCES_FILE="$HARNESS_DIR/sources.conf"
FILES_FILE="$HARNESS_DIR/files.conf"
DOS_PAYLOAD_DIR="${DOS_PAYLOAD_DIR:-$BUILD_DIR/payload}"
RUN_TESTS="${RUN_TESTS:-0}"
TEST_TIMEOUT="${TEST_TIMEOUT:-600}"
BOOT_DONOR_IMAGE="${BOOT_DONOR_IMAGE:-$BUILD_DIR/extracted/pcdos2000/IMAGES/PCDOS_1.DSK}"
DOSBOX_BIN="${DOSBOX_BIN:-/Applications/DOSBox-X.app/Contents/MacOS/dosbox-x}"

# HDD geometries (cylinders, heads, sectors).
HD16_CHS="260,16,63"
HD32_CHS="1023,32,63"

# Build option defaults are defined in lib/build/common.sh.
PINS=()
FILE_ROWS=()

source "$PROJECT_DIR/lib/build/common.sh"

# -----------------------
# Functions
# -----------------------

# Function: prepare_floppy_images
# Create the boot floppy and the FORMAT /S and SYS test targets.
#
# NOTE: supported disk image format is uncompressed IBM DSKF only.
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

  dd if="$BOOT_DONOR_IMAGE" of="$STAGE_DIR/boot.bin" \
    bs=1 skip="$offset" count=512 2>/dev/null ||
    die 'cannot extract FAT12 boot sector'

  [ "$(bytes "$STAGE_DIR/boot.bin")" = 512 ] ||
    die 'invalid FAT12 boot sector size'

  [ "$(od -An -tx1 -j 510 -N 2 "$STAGE_DIR/boot.bin" | tr -d '[:space:]')" = 55aa ] ||
    die 'invalid FAT12 boot sector signature'

  make_image "$OUTPUT_DIR/BOOT.IMG" 1440 PCDOS71 yes

  dd if=/dev/zero of="$OUTPUT_DIR/FLPFMT.IMG" \
    bs=1024 count=1440 2>/dev/null

  [ "$(bytes "$OUTPUT_DIR/FLPFMT.IMG")" = 1474560 ] ||
    die 'wrong image size: FLPFMT.IMG'

  make_image "$OUTPUT_DIR/FLPSYS.IMG" 1440 TEST no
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

  printf 'drive t: file="%s" partition=1\n' "$img" > "$STAGE_DIR/mtoolsrc"
  MTOOLSRC="$STAGE_DIR/mtoolsrc" mdir t: > /dev/null || die "cannot access image: ${img##*/}"
}

# Function: prepare_hdd_images
# Create disposable blank and formatted HDD images in one DOSBox-X session.
prepare_hdd_images () {
  local conf="$STAGE_DIR/autoexec-images"
  mkdir -p "$STAGE_DIR/distfiles/HARNESS"

  cat > "$conf" <<EOF
[dosbox]
fastbioslogo = true
startbanner = false
working directory option = default
working directory default = .

[dos]
ver = 7.1

[autoexec]
@ECHO OFF
IMGMAKE HD16FMT.IMG -t hd -chs $HD16_CHS -nofs
IMGMAKE HD16SYS.IMG -t hd -chs $HD16_CHS -nofs
IMGMAKE HD32FMT.IMG -t hd -chs $HD32_CHS -nofs
IMGMAKE FAT16.IMG -t hd -chs $HD16_CHS -fat 16
IMGMAKE FAT32.IMG -t hd -chs $HD32_CHS -fat 32
IMGMAKE HARNESS.IMG -t hd -chs $HD16_CHS -fat 16
MOUNT T "$STAGE_DIR/distfiles/HARNESS"
COPY Z:\BIN\SHUTDOWN.COM T:\SHUTDOWN.COM
EXIT
EOF

  (
    cd "$OUTPUT_DIR"
    "$DOSBOX_BIN" -defaultdir "$OUTPUT_DIR" -conf "$conf"
  ) || die 'cannot create HDD images'

  [ -s "$STAGE_DIR/distfiles/HARNESS/SHUTDOWN.COM" ] || die 'missing DOSBox-X SHUTDOWN.COM'
  verify_hdd_image "$OUTPUT_DIR/HD16FMT.IMG" "$HD16_CHS" none
  verify_hdd_image "$OUTPUT_DIR/HD16SYS.IMG" "$HD16_CHS" none
  verify_hdd_image "$OUTPUT_DIR/HD32FMT.IMG" "$HD32_CHS" none
  verify_hdd_image "$OUTPUT_DIR/FAT16.IMG" "$HD16_CHS" 16
  verify_hdd_image "$OUTPUT_DIR/FAT32.IMG" "$HD32_CHS" 32
  verify_hdd_image "$OUTPUT_DIR/HARNESS.IMG" "$HD16_CHS" 16
}

# Function: prepare_boot_payload
# Reuse the common file table for the patched DOS files and test tools.
# The "dist" entries are staged locally, not downloaded again.
prepare_boot_payload () {
  local row file component member targets upx

  DISTFILES_DIR="$STAGE_DIR/distfiles"
  cp -R "$HARNESS_DIR/DISTFILES/0000_BOOT/ASSERTRS" "$DISTFILES_DIR/"
  for row in "${FILE_ROWS[@]}"; do
    IFS='|' read -r file component member targets upx <<< "$row"
    if targets_match "$targets" boot; then
      [ -s "$DOS_PAYLOAD_DIR/$file" ] || die "missing patched DOS file: $DOS_PAYLOAD_DIR/$file"
      cp "$DOS_PAYLOAD_DIR/$file" "$DISTFILES_DIR/$file"
    fi
  done

  BOOT_PAYLOAD="$STAGE_DIR/boot-payload"
  prepare_payload "$BOOT_PAYLOAD" 1440 boot support
  [ "${PAYLOAD_FILES[0]}" = IBMBIO.COM ] &&
    [ "${PAYLOAD_FILES[1]}" = IBMDOS.COM ] &&
    [ "${PAYLOAD_FILES[2]}" = COMMAND.COM ] || die 'wrong IBM boot file order'

  # Retain a list of the support files for injection into the actual SYS /
  # FORMAT /S results. Never copy the kernel or COMMAND.COM into them.
  select_payload_files support
  SUPPORT_FILES=("${SELECTED_FILES[@]}")
  copy_payload "$BOOT_PAYLOAD" "$OUTPUT_DIR/BOOT.IMG" "${PAYLOAD_FILES[@]}" ||
    die 'boot floppy payload does not fit'
  mattrib -i "$OUTPUT_DIR/BOOT.IMG" +h +s +r ::IBMBIO.COM ::IBMDOS.COM
}

# Function: prepare_scenario
# Stage the scenario-specific CONFIG.SYS, AUTOEXEC.BAT and TEST.MK.
prepare_scenario () {
  local scenario="$1"
  DISTFILES_DIR="$HARNESS_DIR/DISTFILES/$scenario"
  prepare_payload "$STAGE_DIR/$scenario" 1440 scenario
}

# Function: prepare_images
# Create pristine images, then populate the donor and scenario boot disks.
prepare_images () {
  local scenario name
  mkdir -p "$OUTPUT_DIR"

  echo "Preparing floppy images..."
  prepare_floppy_images

  echo "Preparing hard disk images..."
  prepare_hdd_images

  echo "Preparing boot payload..."
  prepare_boot_payload

  for scenario in 0100_FLOPPY_FORMAT 0110_FLOPPY_SYS 0200_HD_FORMAT 0210_HD_SYS; do
    case "$scenario" in
      0100_FLOPPY_FORMAT) name=FMTBOOT.IMG ;;
      0110_FLOPPY_SYS)    name=SYSBOOT.IMG ;;
      0200_HD_FORMAT)     name=HDFBOOT.IMG ;;
      0210_HD_SYS)        name=HDSBOOT.IMG ;;
    esac

    cp "$OUTPUT_DIR/BOOT.IMG" "$OUTPUT_DIR/$name"
    prepare_scenario "$scenario"
    copy_payload "$STAGE_DIR/$scenario" "$OUTPUT_DIR/$name" "${PAYLOAD_FILES[@]}" ||
      die "scenario files do not fit: $scenario"
  done

  # The boot-check scenario must not be copied onto the test targets yet.
  # FORMAT and SYS must create the system files and boot sectors first.
  prepare_scenario 0120_FLOPPY_BOOT
  prepare_scenario 0000_BOOT
  copy_payload "$STAGE_DIR/0000_BOOT" "$OUTPUT_DIR/BOOT.IMG" "${PAYLOAD_FILES[@]}" ||
    die 'baseline boot files do not fit'
}

# Function: run_dosbox
# Run a real DOS test with a host-side deadline, without mounting host files.
run_dosbox () {
  local conf="$1" pid started="$SECONDS"
  (
    cd "$IMAGE_DIR"
    exec "$DOSBOX_BIN" -defaultdir "$IMAGE_DIR" -conf "$conf"
  ) &
  pid=$!
  while kill -0 "$pid" 2>/dev/null; do
    if [ "$((SECONDS - started))" -ge "$TEST_TIMEOUT" ]; then
      kill "$pid" 2>/dev/null || true
      wait "$pid" 2>/dev/null || true
      die "DOSBox-X timeout: $conf"
    fi
    sleep 1
  done
  wait "$pid" || die "DOSBox-X failed: $conf"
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
# Check that the transferred system files match the patched source files.
# For HDDs, access the first partition via an explicit mtools drive.
verify_system_files () {
  local img="$1" kind="$2" file
  mkdir -p "$STAGE_DIR/verify"
  if [ "$kind" = hd ]; then
    printf 'drive t: file="%s" partition=1\n' "$img" > "$STAGE_DIR/mtoolsrc"
  fi
  for file in IBMBIO.COM IBMDOS.COM COMMAND.COM; do
    if [ "$kind" = hd ]; then
      MTOOLSRC="$STAGE_DIR/mtoolsrc" mcopy -o "t:/$file" "$STAGE_DIR/verify/$file"
    else
      mcopy -o -i "$img" "::$file" "$STAGE_DIR/verify/$file"
    fi
    cmp -s "$BOOT_PAYLOAD/$file" "$STAGE_DIR/verify/$file" ||
      die "system file mismatch: ${img##*/}: $file"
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
# Prepare and boot the actual result of FORMAT /S or SYS, with no donor attached.
run_floppy_boot () {
  local name="$1" img="$IMAGE_DIR/$1" conf="$STAGE_DIR/$1.conf"
  local scenario="$HARNESS_DIR/DISTFILES/0120_FLOPPY_BOOT"

  echo "Test 0120_FLOPPY_BOOT: $name"
  verify_system_files "$img" floppy
  copy_payload "$BOOT_PAYLOAD" "$img" "${SUPPORT_FILES[@]}" ||
    die "boot-check tools do not fit: $name"
  copy_payload "$STAGE_DIR/0120_FLOPPY_BOOT" "$img" CONFIG.SYS AUTOEXEC.BAT TEST.MK ||
    die "boot-check startup files do not fit: ${img##*/}"
  sed "s/@TARGET@/$name/g" "$scenario/dosbox.conf" > "$conf"
  run_dosbox "$conf"
  check_marker "$img" RESULT.TXT PASS
}

# Function: run_hdd_test
# Start FDISK, wait for the guest reboot/poweroff, verify the MBR, then
# start a separate VM session to format the now-partitioned disk.
run_hdd_test () {
  local scenario="$HARNESS_DIR/DISTFILES/$1"
  local boot="$IMAGE_DIR/$2" disk="$IMAGE_DIR/$3"

  echo "Test $1"
  run_dosbox "$scenario/dosbox.conf"
  check_marker "$boot" PART.OK REBOOTED
  verify_partition "$disk"
  printf 'FORMAT\r\n' > "$STAGE_DIR/RUNFMT.TAG"
  mcopy -i "$boot" "$STAGE_DIR/RUNFMT.TAG" ::RUNFMT.TAG
  run_dosbox "$scenario/dosbox-format.conf"
  check_marker "$boot" RESULT.TXT PASS
  verify_hdd_image "$disk" "$HD16_CHS" 16
  verify_system_files "$disk" hd
}

# Function: run_tests
# Prototype runner, opt in only. Default invocation prepares images.
run_tests () {
  echo "Test 0000_BOOT"
  run_dosbox "$HARNESS_DIR/DISTFILES/0000_BOOT/dosbox.conf"
  check_marker "$IMAGE_DIR/BOOT.IMG" RESULT.TXT PASS

  echo "Test 0100_FLOPPY_FORMAT"
  run_dosbox "$HARNESS_DIR/DISTFILES/0100_FLOPPY_FORMAT/dosbox.conf"
  check_marker "$IMAGE_DIR/FMTBOOT.IMG" RESULT.TXT PASS

  echo "Test 0110_FLOPPY_SYS"
  run_dosbox "$HARNESS_DIR/DISTFILES/0110_FLOPPY_SYS/dosbox.conf"
  check_marker "$IMAGE_DIR/SYSBOOT.IMG" RESULT.TXT PASS

  run_floppy_boot FLPFMT.IMG
  run_floppy_boot FLPSYS.IMG

  run_hdd_test 0200_HD_FORMAT HDFBOOT.IMG HD16FMT.IMG
  run_hdd_test 0210_HD_SYS HDSBOOT.IMG HD16SYS.IMG
  echo 'Initial test scenarios passed.'
}

# -----------------------
# Init
# -----------------------

parse_args "$@"
check_tools 7zz od mattrib mmd mtype cmp sed "$DOSBOX_BIN"
case "$RUN_TESTS" in
  0|1) ;;
  *) die 'RUN_TESTS must be 0 or 1' ;;
esac
case "$TEST_TIMEOUT" in
  ''|*[!0-9]*|0*) die 'TEST_TIMEOUT must be a positive number of seconds' ;;
esac
[ -d "$DOS_PAYLOAD_DIR" ] || die "missing DOS payload: $DOS_PAYLOAD_DIR (run build.sh first)"
check_metadata

mkdir -p "$CACHE_DIR" "$TEST_DIR"
STAGE_DIR="$(mktemp -d "$BUILD_DIR/stage.XXXXXX")"
trap exit_function EXIT

OUTPUT_DIR="$STAGE_DIR/out"
ARCHIVE_MANIFEST_FILE="$STAGE_DIR/archives.manifest.txt"

# -----------------------
# Main
# -----------------------

load_sources
load_files boot support scenario
fetch_sources
prepare_images
publish_images

echo "Test images: $IMAGE_DIR"
if [ "$RUN_TESTS" = 1 ]; then
  run_tests
fi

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
