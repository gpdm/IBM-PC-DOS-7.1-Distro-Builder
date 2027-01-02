#!/usr/bin/env bash

t1002_runner () {
  case "$1" in
    register_case|run_case)
      "$1" t1002 run_windows_start
      ;;
  esac
}
