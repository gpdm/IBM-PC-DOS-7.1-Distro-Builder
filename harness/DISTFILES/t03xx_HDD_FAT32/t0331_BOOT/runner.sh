#!/usr/bin/env bash

t0331_runner () {
  case "$1" in
    register_case|run_case)
      "$1" t0331 run_hdd_boot t03xx_HDD_FAT32/t0331_BOOT \
        t0301_HD_FORMAT32_TARGET.img
      ;;
  esac
}
