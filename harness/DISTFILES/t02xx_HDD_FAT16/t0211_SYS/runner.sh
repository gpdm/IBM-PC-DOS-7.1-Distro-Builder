#!/usr/bin/env bash

t0211_runner () {
  case "$1" in
    register_case|run_case)
      "$1" t0211 run_fat16_format t02xx_HDD_FAT16/t0211_SYS \
        t0211_HD_SYS_BOOT.img t0211_HD_SYS_TARGET.img
      ;;
  esac
}
