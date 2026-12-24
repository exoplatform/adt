#!/bin/bash
# A failed transfer to DS_TARGET_SERVER must not abort the dump (the instance is stopped at that point and still has
# to be started), and must still fail the job at the end.
#
#   tests/dataset_transfer_test.sh
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(dirname "$HERE")"
fail=0
run() { # rsync exit code -> output of transfer, a marker, then the end-of-run check
  bash -c '
    SCRIPT_DIR="$1"; ADT_DEBUG=false; source "$1/_functions_core.sh"; source "$1/_functions.sh" >/dev/null 2>&1
    echo_info() { :; }; echo_warn() { :; }; echo_error() { echo "$*"; }
    set -eu
    eval "rsync() { return $2; }"
    DS_DIR=/nowhere DS_FILENAME=x DS_TARGET_SERVER=host
    do_transfer_dataset
    echo continued
    assert_dataset_transferred
    echo succeeded' _ "$ROOT" "$1" 2>&1
}
out="$(run 0)"
case "$out" in *continued*succeeded*) ;; *) echo "FAIL: successful transfer: $out"; fail=1;; esac
out="$(run 12)"; rc=$?
case "$out" in *continued*) ;; *) echo "FAIL: a failed transfer aborted the dump: $out"; fail=1;; esac
case "$out" in *succeeded*) echo "FAIL: a failed transfer is reported as success"; fail=1;; esac
[ "$rc" -ne 0 ] || { echo "FAIL: exit code 0 after a failed transfer"; fail=1; }
grep -qE '^assert_dataset_transferred$' "$ROOT/adt.sh" || { echo "FAIL: adt.sh does not check the transfer at the end"; fail=1; }
[ "$fail" -eq 0 ] && echo "dataset_transfer: ok" || { echo "dataset_transfer: FAILED"; exit 1; }
