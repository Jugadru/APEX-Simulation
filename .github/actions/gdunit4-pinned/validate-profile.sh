#!/usr/bin/env bash
# APEX supports one reviewed invocation; reject all others before downloads.
set -euo pipefail
require() {
  if [[ "$2" != "$3" ]]; then
    printf 'Unsupported APEX GdUnit4 profile field: %s\n' "$1" >&2
    exit 64
  fi
}
require runner_os "${RUNNER_OS:-}" Linux
require runner_arch "${RUNNER_ARCH:-}" X64
require godot "${APEX_GODOT:-}" 4.7.2
require status "${APEX_STATUS:-}" stable
require net "${APEX_NET:-}" false
require mono "${APEX_MONO:-}" false
require plugin "${APEX_PLUGIN:-}" v6.2.0
require project "${APEX_PROJECT:-}" ./
require headless "${APEX_HEADLESS:-}" true
require paths "${APEX_PATHS:-}" res://tests/gdunit
require arguments "${APEX_ARGS:-}" --ignoreHeadlessMode
require timeout "${APEX_TIMEOUT:-}" 10
require retries "${APEX_RETRIES:-}" 0
require warnings "${APEX_WARNINGS:-}" false
require publish "${APEX_PUBLISH:-}" false
require upload "${APEX_UPLOAD:-}" true
require report "${APEX_REPORT:-}" test-report.xml
require selftest "${GDUNIT_SELFTEST:-}" ''
printf 'APEX_GDUNIT_PROFILE_PASS\n'
