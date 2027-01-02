#!/usr/bin/env bash

t0501_run_test () {
  local id="$1" scenario="$(dirname "${BASH_SOURCE[0]}")"
  local disk="$IMAGE_DIR/t0211_HD_SYS_TARGET.img" volume

  volume="$(partition_volume "$disk")"
  reset_guest_logs "$volume"
  [ -s "$DOS_PAYLOAD_DIR/SETVER.EXE" ] || die 'missing SETVER test DOS file: SETVER.EXE'
  copy_scenario_files "$scenario" "$volume" yes

  run_guest "$id" "$volume" "$scenario"
}

t0501_runner () {
  case "$1" in
    register_case|run_case)
      "$1" t0501 t0501_run_test
      ;;
  esac
}
