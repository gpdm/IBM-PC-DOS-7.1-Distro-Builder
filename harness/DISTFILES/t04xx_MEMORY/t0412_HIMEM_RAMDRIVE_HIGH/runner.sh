#!/usr/bin/env bash

t0412_runner () {
  case "$1" in
    register_case|run_case)
      "$1" t0412 run_memory_test t0412_HIMEM_RAMDRIVE_HIGH
      ;;
  esac
}
