#!/usr/bin/env bash

t0001_runner () {
  case "$1" in
    register_case|run_case)
      "$1" t0001 run_floppy_test t0001_BOOT.img t00xx_BOOT/t0001_BOOT
      ;;
  esac
}
