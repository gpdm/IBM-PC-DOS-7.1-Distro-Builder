#!/usr/bin/env bash

runner_t0402 () {
  case "$1" in
    register_case|run_case)
      "$1" t0402 run_memory_test t0402_HIMEM_HIGH
      ;;
  esac
}
