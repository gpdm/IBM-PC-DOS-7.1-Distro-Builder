#!/usr/bin/env bash

runner_t0422 () {
  case "$1" in
    register_case|run_case)
      "$1" t0422 run_memory_test t0422_HIMEM_EMM386_HIGH
      ;;
  esac
}
