#!/usr/bin/env bash

t0401_runner () {
  case "$1" in
    register_case|run_case)
      "$1" t0401 run_memory_test t0401_HIMEM_LOW
      ;;
  esac
}
