#!/usr/bin/env bash

runner_t0421 () {
  case "$1" in
    register_case|run_case)
      "$1" t0421 run_memory_test t0421_HIMEM_EMM386_LOW
      ;;
  esac
}
