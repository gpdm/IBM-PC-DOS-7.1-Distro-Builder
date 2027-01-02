#!/usr/bin/env bash

runner_t0321 () {
  case "$1" in
    register_case|run_case)
      "$1" t0321 run_fat32_format_sys
      ;;
  esac
}
