#!/usr/bin/env bash

run_driver_test () {
  local id="$1" scenario="$(dirname "${BASH_SOURCE[0]}")"
  local disk="$IMAGE_DIR/t0211_HD_SYS_TARGET.img" volume

  volume="$(partition_volume "$disk")"
  reset_guest_logs "$volume"
  [ -s "$DOS_PAYLOAD_DIR/DRIVER.SYS" ] || die 'missing test DOS file: DRIVER.SYS'
  copy_scenario_files "$scenario" "$volume" yes

  run_guest "$id" "$volume" "$scenario"
}

runner_t0504 () {
  case "$1" in
    register_case|run_case)
      "$1" t0504 run_driver_test
      ;;
  esac
}
