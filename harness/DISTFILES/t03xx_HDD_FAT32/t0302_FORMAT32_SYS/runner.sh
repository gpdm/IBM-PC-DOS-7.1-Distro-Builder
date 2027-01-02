#!/usr/bin/env bash

runner_t0302 () {
  case "$1" in
    register_case|run_case)
      "$1" t0302 run_fat32_format t0302_FORMAT32_SYS
      ;;
  esac
}
