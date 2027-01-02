#!/usr/bin/env bash

t0111_runner () {
  case "$1" in
    register_case|run_case)
      "$1" t0111 run_floppy_test t0111_FLOPPY_SYS_BOOT.img \
        t01xx_FLOPPY/t0111_SYS t0111_FLOPPY_SYS_TARGET.img
      ;;
  esac
}
