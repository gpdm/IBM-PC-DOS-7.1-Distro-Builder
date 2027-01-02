#!/usr/bin/env bash

run_setver_test () {
  local id="$1" scenario="$HARNESS_DIR/DISTFILES/t05xx_DRIVERS/t0501_SETVER"
  local disk="$IMAGE_DIR/t0211_HD_SYS_TARGET.img" volume

  volume="$(partition_volume "$disk")"
  reset_guest_logs "$volume"
  [ -s "$DOS_PAYLOAD_DIR/SETVER.EXE" ] || die 'missing SETVER test DOS file: SETVER.EXE'
  copy_scenario_files "$scenario" "$volume" yes

  run_guest "$id" "$volume" "$scenario"
}

runner_t0501 () {
  case "$1" in
    register_case|run_case)
      "$1" t0501 run_setver_test
      ;;
  esac
}
