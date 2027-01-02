#!/usr/bin/env bash

runner_t0221 () {
  case "$1" in
    register_case|run_case)
      "$1" t0221 run_hdd_boot t02xx_HDD_FAT16/t0221_BOOT_FORMAT \
        t0201_HD_FORMAT_TARGET.img
      ;;
  esac
}
