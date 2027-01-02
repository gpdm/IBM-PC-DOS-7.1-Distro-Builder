#!/usr/bin/env bash

t0121_runner () {
  case "$1" in
    register_case|run_case)
      "$1" t0121 run_floppy_boot t01xx_FLOPPY/t0121_BOOT_FORMAT \
        t0101_FLOPPY_FORMAT_TARGET.img
      ;;
  esac
}
