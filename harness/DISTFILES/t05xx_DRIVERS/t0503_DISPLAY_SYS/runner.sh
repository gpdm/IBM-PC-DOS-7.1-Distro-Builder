#!/usr/bin/env bash

run_display_test () {
  local id="$1" scenario="$(dirname "${BASH_SOURCE[0]}")"
  local disk="$IMAGE_DIR/t0211_HD_SYS_TARGET.img" volume

  volume="$(partition_volume "$disk")"
  reset_guest_logs "$volume"
  [ -s "$DOS_PAYLOAD_DIR/DISPLAY.SYS" ] || die 'missing test DOS file: DISPLAY.SYS'
  [ -s "$DOS_PAYLOAD_DIR/EGA.CPI" ] || die 'missing test DOS file: EGA.CPI'
  copy_scenario_files "$scenario" "$volume" yes

  run_guest "$id" "$volume" "$scenario"
}

runner_t0503 () {
  case "$1" in
    register_case|run_case)
      "$1" t0503 run_display_test
      ;;
  esac
}
