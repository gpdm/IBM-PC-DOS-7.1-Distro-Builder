#!/usr/bin/env bash

runner_t0412 () {
  case "$1" in
    register_case|run_case)
      "$1" t0412 run_memory_test t0412_HIMEM_RAMDRIVE_HIGH
      ;;
  esac
}
