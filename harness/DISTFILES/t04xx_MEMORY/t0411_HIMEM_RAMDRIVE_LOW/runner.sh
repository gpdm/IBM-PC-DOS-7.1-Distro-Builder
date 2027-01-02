#!/usr/bin/env bash

t0411_runner () {
  case "$1" in
    register_case|run_case)
      "$1" t0411 run_memory_test t0411_HIMEM_RAMDRIVE_LOW
      ;;
  esac
}
