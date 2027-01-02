#!/usr/bin/env bash

t1003_runner () {
  case "$1" in
    register_case|run_case)
      "$1" t1003 run_windows_benchmark
      ;;
  esac
}
