#!/usr/bin/env bash

t0222_runner () {
  case "$1" in
    register_case|run_case)
      "$1" t0222 run_hdd_boot t02xx_HDD_FAT16/t0222_BOOT_SYS \
        t0211_HD_SYS_TARGET.img
      ;;
  esac
}
