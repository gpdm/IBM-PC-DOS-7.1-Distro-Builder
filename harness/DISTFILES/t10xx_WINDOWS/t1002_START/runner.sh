#!/usr/bin/env bash

runner_t1002 () {
  case "$1" in
    register_case|run_case)
      "$1" t1002 run_windows_start
      ;;
  esac
}
