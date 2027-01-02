#!/usr/bin/env bash

runner_t0501 () {
  case "$1" in
    register_case|run_case)
      "$1" t0501 run_setver_test
      ;;
  esac
}
