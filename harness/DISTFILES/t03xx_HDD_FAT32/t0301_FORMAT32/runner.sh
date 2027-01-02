#!/usr/bin/env bash

runner_t0301 () {
  case "$1" in
    register_case|run_case)
      "$1" t0301 run_fat32_format t0301_FORMAT32
      ;;
  esac
}
