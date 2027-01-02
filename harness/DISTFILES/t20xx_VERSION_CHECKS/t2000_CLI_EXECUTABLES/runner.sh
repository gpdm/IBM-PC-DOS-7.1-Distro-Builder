#!/usr/bin/env bash
# DOS executable version compatibility tests.
# Copyright (C) 2026 Gianpaolo Del Matto (The Phintage Collector)
# SPDX-License-Identifier: GPL-3.0-or-later

VERSION_CASES=()

t2000_load_version_cases () {
  local files file number=2001 line mode keys extra override
  local -a overrides=()
  VERSION_CASES=()

  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%$'\r'}"
    case "$line" in
      ''|\#*) continue ;;
    esac
    IFS='|' read -r file mode keys extra <<< "$line"
    [[ "$line" == *'|'*'|'* ]] && [ -z "$extra" ] ||
      die "invalid override row: $line"
    file="$(printf '%s' "$file" | tr '[:lower:]' '[:upper:]')"
    mode="$(printf '%s' "$mode" | tr '[:lower:]' '[:upper:]')"
    case "$file" in
      ''|/*|*'\'*) die "expected a relative DOS payload path: $file" ;;
    esac
    case "$mode" in
      EXCLUDE)
        [ -z "$keys" ] || die "excluded file cannot have keys: $file"
        ;;
      '') ;;
      *) die "invalid override mode: $mode ($file)" ;;
    esac
    for override in ${overrides[@]+"${overrides[@]}"}; do
      [ "${override%%|*}" != "$file" ] || die "duplicate override: $file"
    done
    overrides+=("$file|$mode|$keys")
  done < "$SCENARIO/overrides.conf"

  files="$(cd "$DOS_PAYLOAD_DIR" && find . -type f \
    ! -name '._*' \( -iname '*.exe' -o -iname '*.com' \) | sort)" ||
    die 'cannot enumerate DOS executables'
  [ -n "$files" ] || die 'no EXE or COM files in DOS payload'

  while IFS= read -r file; do
    file="${file#./}"
    file="$(printf '%s' "$file" | tr '[:lower:]' '[:upper:]')"
    keys=
    for override in ${overrides[@]+"${overrides[@]}"}; do
      [ "${override%%|*}" = "$file" ] || continue
      IFS='|' read -r _ mode keys <<< "$override"
      [ "$mode" != EXCLUDE ] || continue 2
      break
    done
    # DOS requires paths addressable by 8.3 names.
    [[ "$file" =~ ^([a-zA-Z0-9_~+-]{1,8}/)*[a-zA-Z0-9_~+-]{1,8}\.[a-zA-Z0-9]{3}$ ]] ||
      die "unsupported DOS executable path: $file"
    # Assign IDs after exclusions to avoid gaps.
    VERSION_CASES+=("t$number|$file|$keys")
    number=$((number + 1))
  done <<< "$files"
}

# Use the same test definitions for the guest and the reporter.
t2000_prepare_version_report_plan () {
  local row
  local plan="$TEST_DIR/TEST_t2000.MK"
  [ -n "${VERSION_CASES[0]:-}" ] || return 0
  mkdir -p "$TEST_DIR/t2000"
  t2000_write_version_makefile > "$TEST_DIR/t2000/TEST.MK"
  {
    printf '!include "%s"\n' "$TEST_MK"
    printf 'DOS_VERSION: t20xx'
    for row in "${VERSION_CASES[@]}"; do
      printf ' %s' "${row%%|*}"
    done
    printf '\n!include "%s"\n' "$TEST_DIR/t2000/TEST.MK"
  } > "$plan"
  TEST_MK="$plan"
}

t2000_write_version_makefile () {
  local row id file keys dospath artifact
  printf '%s\r\n' '# Case: t2000 Executable version checks' \
    'LOG_ROOT_DIR = $(BOOT_DRIVE)\LOGS' \
    'TEST_ROOT_DIR = $(LOG_ROOT_DIR)\TEST' \
    'ARTIFACTS_DIR = $(TEST_ROOT_DIR)\ARTIFACT' \
    'TESTLOG = $(TEST_ROOT_DIR)\TEST.LOG' '' \
    'all: test .SYMBOLIC' 'test: prep t20xx &'
  for row in "${VERSION_CASES[@]}"; do
    printf '    %s &\r\n' "${row%%|*}"
  done
  printf '%s\r\n' '    .SYMBOLIC' '' 'prep: .SYMBOLIC' \
    '    @if not exist $(LOG_ROOT_DIR)\NUL mkdir $(LOG_ROOT_DIR)' \
    '    @if not exist $(TEST_ROOT_DIR)\NUL mkdir $(TEST_ROOT_DIR)' \
    '    @if not exist $(ARTIFACTS_DIR)\NUL mkdir $(ARTIFACTS_DIR)'

  printf '%s\r\n' '' 't20xx: .SYMBOLIC' \
    '    @echo [t20xx] DOS version compatibility >> $(TESTLOG)'

  for row in "${VERSION_CASES[@]}"; do
    IFS='|' read -r id file keys <<< "$row"
    printf '\r\n%s: .SYMBOLIC\r\n' "$id"
    printf '    @echo [%s] %s >> $(TESTLOG)\r\n' "$id" "$file"
    if ! test_selected "$id"; then
      printf '    @echo [%s] DISABLED >> $(TESTLOG)\r\n' "$id"
      continue
    fi
    dospath="C:\\DOS\\${file//\//\\}"
    artifact="T${id#t}.LOG"
    if [ -n "$keys" ]; then
      printf '    -C:\\HARNESS\\STUFFIT.COM %s\r\n' "$keys"
    fi
    # Ignore the exit code because the host checks the captured output.
    printf '    -C:\\HARNESS\\ROUTPUT.COM $(ARTIFACTS_DIR)\\%s %s /?\r\n' "$artifact" "$dospath"
    printf '    @echo [%s] COMPLETED (evaluation pending) >> $(TESTLOG)\r\n' "$id"
  done
}

t2000_collect_version_results () {
  local guest_log line tag status id artifact row completed= rc=0
  local pattern='(incorrect|wrong|invalid|unsupported)[[:space:]]+DOS[[:space:]]+version|DOS[[:space:]]+version[[:space:]]+(error|mismatch|not supported)'

  # Capture guest logs without writing unevaluated results to TEST.LOG.
  guest_log="$(TEST_LOG=/dev/null collect_guest_logs "$1" t2000)" ||
    return 1

  while IFS= read -r line; do
    read -r tag status <<< "$line"
    id="${tag:1:5}"

    case "$status" in
      'COMPLETED (evaluation pending)')
        completed+=" $id"
        artifact="$ARTIFACT_DIR/T${id#t}.LOG"

        if [ ! -f "$artifact" ]; then
          line="$tag FAILED: Could not collect command output"
          rc=1
        elif grep -aEiq "$pattern" "$artifact"; then
          grep -aEi "$pattern" "$artifact" | tr -d '\r' | tee -a "$TEST_LOG"
          line="$tag FAILED: DOS version error"
          rc=1
        else
          line="$tag PASSED"
        fi
        ;;

      DISABLED)
        completed+=" $id"
        ;;
    esac

    printf '%s\n' "$line" | tee -a "$TEST_LOG"
  done <<< "$guest_log"

  for row in "${VERSION_CASES[@]}"; do
    [[ "$completed " == *" ${row%%|*} "* ]] || return 1
  done

  return "$rc"
}

t2000_run_test () {
  local disk="$IMAGE_DIR/t0211_HD_SYS_TARGET.img" volume row id first= guest_id=t2000
  [ -n "${VERSION_CASES[0]:-}" ] || return 0

  for row in "${VERSION_CASES[@]}"; do
    id="${row%%|*}"
    if test_selected "$id"; then
      first="$id"
      break
    fi
  done

  if [ -z "$first" ]; then
    for row in "${VERSION_CASES[@]}"; do
      echo "[${row%%|*}] DISABLED" | tee -a "$TEST_LOG"
    done
    return 0
  fi

  volume="$(partition_volume "$disk")"
  reset_guest_logs "$volume"
  copy_scenario_files "$SCENARIO" "$volume" yes
  mcopy -o -i "$volume" "$BOOT_PAYLOAD/HARNESS/ROUTPUT.COM" ::/HARNESS/ROUTPUT.COM ||
    die 'cannot copy ROUTPUT.COM for DOS version tests'
  mcopy -o -i "$volume" "$TEST_DIR/t2000/TEST.MK" ::TEST.MK ||
    die 'cannot copy generated DOS version TEST.MK'
  # Match the interactive selector to disable the DOSBox timeout.
  if [ "$INTERACTIVE_TEST" = "$first" ]; then
    guest_id="$first"
    interactive_autoexec "$first" INTERACTIVE < "$HARNESS_DIR/DISTFILES/AUTOEXEC.BAT" |
      mcopy -o -i "$volume" - ::AUTOEXEC.BAT || die 'cannot copy interactive AUTOEXEC.BAT'
  fi
  run_guest "$guest_id" "$volume" "$SCENARIO" no t2000_collect_version_results
}

t2000_runner () {
  local SCENARIO="$(dirname "${BASH_SOURCE[0]}")"
  local action="$1" row
  shift
  case "$action" in
    register_case)
      t2000_load_version_cases
      for row in ${VERSION_CASES[@]+"${VERSION_CASES[@]}"}; do
        register_case "${row%%|*}"
        DYNAMIC_TEST_ROWS+=("${row%%|*}|t0222")
      done
      ;;
    select)
      if [ "$1" = t2000 ]; then
        [ -n "${VERSION_CASES[0]:-}" ] || die 'no enabled executable version tests'
        for row in "${VERSION_CASES[@]}"; do
          SELECTED_TESTS="$SELECTED_TESTS ${row%%|*}"
        done
      fi
      ;;
    prepare)
      t2000_prepare_version_report_plan
      ;;
    run_case)
      t2000_run_test
      ;;
  esac
}
