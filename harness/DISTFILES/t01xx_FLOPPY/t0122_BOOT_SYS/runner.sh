#!/usr/bin/env bash

runner_t0122 () {
  case "$1" in
    register_case|run_case)
      "$1" t0122 run_floppy_boot t01xx_FLOPPY/t0122_BOOT_SYS \
        t0111_FLOPPY_SYS_TARGET.img
      ;;
  esac
}
