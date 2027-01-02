#!/usr/bin/env bash

t0432_runner () {
  case "$1" in
    register_case|run_case)
      "$1" t0432 run_memory_test t0432_HIMEM_EMM386_RAMDRIVE_HIGH
      ;;
  esac
}
