#!/usr/bin/env bash

run_ansi_test () {
  local id="$1" scenario="$HARNESS_DIR/DISTFILES/t05xx_DRIVERS/t0502_ANSI"
  local disk="$IMAGE_DIR/t0211_HD_SYS_TARGET.img" volume

  volume="$(partition_volume "$disk")"
  reset_guest_logs "$volume"
  [ -s "$DOS_PAYLOAD_DIR/ANSI.SYS" ] || die 'missing test DOS file: ANSI.SYS'
  copy_scenario_files "$scenario" "$volume" yes

  run_guest "$id" "$volume" "$scenario"
}

runner_t0502 () {
  case "$1" in
    register_case|run_case)
      "$1" t0502 run_ansi_test
      ;;
  esac
}
