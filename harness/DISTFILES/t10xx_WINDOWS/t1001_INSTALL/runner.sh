#!/usr/bin/env bash

t1001_runner () {
  case "$1" in
    register_case|run_case)
      "$1" t1001 run_windows_install
      ;;
  esac
}
