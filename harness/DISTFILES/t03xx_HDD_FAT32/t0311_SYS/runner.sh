#!/usr/bin/env bash

t0311_runner () {
  case "$1" in
    register_case|run_case)
      "$1" t0311 run_fat32_sys
      ;;
  esac
}
