#!/usr/bin/env bash

t0302_runner () {
  case "$1" in
    register_case|run_case)
      "$1" t0302 run_fat32_format t0302_FORMAT32_SYS
      ;;
  esac
}
