#!/usr/bin/env bash

t0332_runner () {
  case "$1" in
    register_case|run_case)
      "$1" t0332 run_hdd_boot t03xx_HDD_FAT32/t0332_BOOT \
        t0302_HD_FORMAT32_TARGET.img
      ;;
  esac
}
