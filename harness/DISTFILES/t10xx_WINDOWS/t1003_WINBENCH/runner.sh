#!/usr/bin/env bash

runner_t1003 () {
  case "$1" in
    register_case|run_case)
      "$1" t1003 run_windows_benchmark
      ;;
  esac
}
