#!/bin/bash
# do_display_root_password (_functions_plf.sh) shows the root password the server generated at its first start
# (DEPLOYMENT_ROOT_PASSWORD_RANDOM=true). It is silent for every instance that does not ask for it, for one whose password comes
# from a file (nothing is generated) and when the account setup is skipped; a missing file (a restart) is reported without waiting, never a failure.
# The password is read from the file and never reaches a command line. The function is taken from the source, so this tests what runs.
#
#   tests/root_password_display_test.sh
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(dirname "$HERE")"
fail=0
check() { [ "$2" = "$3" ] || { echo "FAIL: $1: got [$(printf '%q' "$2")], want [$(printf '%q' "$3")]"; fail=1; }; }
has() { case "$2" in *"$3"*) ;; *) echo "FAIL: $1: [$3] not in [$2]"; fail=1;; esac; }
hasnt() { case "$2" in *"$3"*) echo "FAIL: $1: [$3] in [$2]"; fail=1;; esac; }

W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT
FN="$(sed -n '/^do_display_root_password() {/,/^}/p' "$ROOT/_functions_plf.sh")"
[ -n "$FN" ] || { echo "FAIL: do_display_root_password not found"; exit 1; }

PW='Ab3-xY_z9KqLmNpRsTuVwXyZ'
# run <name> <env assignments...>: a fresh instance directory; curl is a stub that writes the password file when asked to
mk() { # name rendered_random rendered_file -> instance dir
  local d="$W/$1"; mkdir -p "$d/bin" "$d/gatein/data/bootstrap"
  { echo "[ -z \$EXO_ROOT_PASSWORD_RANDOM ] && EXO_ROOT_PASSWORD_RANDOM=\"$2\""; echo "[ -z \$EXO_ROOT_PASSWORD_FILE ] && EXO_ROOT_PASSWORD_FILE=\"$3\""; } > "$d/bin/setenv-local.sh"
  echo "$d"
}
run() { # dir curl-writes(yes|no) [VAR=value ...] -> output (stdout+stderr), curl arguments in $dir/curl.args
  local d="$1" writes="$2"; shift 2
  env "$@" bash -c '
    DEPLOYMENT_DIR="$1"; DEPLOYMENT_DATA_DIR=/gatein/data; DEPLOYMENT_HTTP_PORT=8080; ADT_ROOT_PASSWORD_WAIT=2
    shift; writes="$1"; shift
    echo_info() { echo "INFO $*"; }; echo_warn() { echo "WARN $*"; }
    curl() { echo "$*" >> "$DEPLOYMENT_DIR/curl.args"
             [ "$writes" = yes ] && { umask 077; printf "%s\n" "'"$PW"'" > "$DEPLOYMENT_DIR/gatein/data/bootstrap/root-password"; }; return 0; }
    sleep() { :; }
    '"$FN"'
    do_display_root_password' _ "$d" "$writes" 2>&1
}

# 1. asked through the rendered default: the request is made, the password is shown with its file
d="$(mk on true "")"; out="$(run "$d" yes)"
has "random: login" "$out" "Login    : root"; has "random: password" "$out" "Password : $PW"; has "random: file" "$out" "$d/gatein/data/bootstrap/root-password"
has "random: one request to the portal" "$(cat "$d/curl.args")" "http://localhost:8080/portal/"
hasnt "random: the password is on no command line" "$(cat "$d/curl.args")" "$PW"

# 2. asked through the environment, whatever the rendered default says
d="$(mk env false "")"; out="$(run "$d" yes EXO_ROOT_PASSWORD_RANDOM=true)"; has "env: password" "$out" "Password : $PW"

# 3. not asked (rendered false, option absent from an old file): silent, no request
d="$(mk off false "")"; out="$(run "$d" yes)"; check "off: silent" "$out" ""; [ -e "$d/curl.args" ] && { echo "FAIL: off: a request was made"; fail=1; }
d="$W/old"; mkdir -p "$d/bin" "$d/gatein/data/bootstrap"; echo '# an older setenv-local.sh' > "$d/bin/setenv-local.sh"
out="$(run "$d" yes)"; check "old file: silent" "$out" ""; [ -e "$d/curl.args" ] && { echo "FAIL: old file: a request was made"; fail=1; }
d="$W/nofile"; mkdir -p "$d/gatein/data"; out="$(run "$d" yes)"; check "no bin file: silent" "$out" ""

# 4. a password file takes priority: nothing is generated, nothing is shown
d="$(mk custom true /srv/secrets/root.pw)"; out="$(run "$d" yes)"; check "rendered password file: silent" "$out" ""
d="$(mk customenv true "")"; out="$(run "$d" yes EXO_ROOT_PASSWORD_FILE=/srv/secrets/root.pw)"; check "env password file: silent" "$out" ""

# 5. the account setup is skipped: the server generates nothing
d="$(mk skip true "")"; out="$(run "$d" yes DEPLOYMENT_SKIP_ACCOUNT_SETUP=true)"; check "skip: silent" "$out" ""

# 6. no file after the wait (already changed, or not generated): a warning, and the start goes on
d="$(mk missing true "")"; out="$(run "$d" no)"; has "missing: reported" "$out" "INFO Root account: no generated password to show"; hasnt "missing: not a warning" "$out" "WARN"; hasnt "missing: no password" "$out" "Password :"
check "missing: the server answered, asked once" "$(wc -l < "$d/curl.args" | tr -d " ")" "1"

[ "$fail" -eq 0 ] && echo "root_password_display: ok" || { echo "root_password_display: FAILED"; exit 1; }
