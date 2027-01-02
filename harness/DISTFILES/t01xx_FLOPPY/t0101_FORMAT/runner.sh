#!/usr/bin/env bash

runner_t0101 () {
  case "$1" in
    register_case|run_case)
      "$1" t0101 run_floppy_test t0101_FLOPPY_FORMAT_BOOT.img \
        t01xx_FLOPPY/t0101_FORMAT t0101_FLOPPY_FORMAT_TARGET.img
      ;;
  esac
}
