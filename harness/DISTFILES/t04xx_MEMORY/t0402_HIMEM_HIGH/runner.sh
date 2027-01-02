#!/usr/bin/env bash

t0402_runner () {
  case "$1" in
    register_case|run_case)
      "$1" t0402 run_memory_test t0402_HIMEM_HIGH
      ;;
  esac
}
