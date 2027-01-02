#!/usr/bin/env bash

t0431_runner () {
  case "$1" in
    register_case|run_case)
      "$1" t0431 run_memory_test t0431_HIMEM_EMM386_RAMDRIVE_LOW
      ;;
  esac
}
