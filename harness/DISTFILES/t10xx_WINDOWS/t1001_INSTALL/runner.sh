#!/usr/bin/env bash

runner_t1001 () {
  case "$1" in
    register_case|run_case)
      "$1" t1001 run_windows_install
      ;;
  esac
}
