#!/usr/bin/env bash

runner_t0201 () {
  case "$1" in
    register_case|run_case)
      "$1" t0201 run_fat16_format t02xx_HDD_FAT16/t0201_FORMAT \
        t0201_HD_FORMAT_BOOT.img t0201_HD_FORMAT_TARGET.img
      ;;
  esac
}
