#!/bin/bash
# The root password outside the start: its file is only checked when it is rendered (deploy) and must be one the server accepts,
# the generated one goes away with the data it belongs to, never enters a dataset, and every Tomcat template passes the options.
# The functions are taken from the source, so this tests what runs.
#
#   tests/root_password_review_test.sh
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(dirname "$HERE")"
fail=0
check() { [ "$2" = "$3" ] || { echo "FAIL: $1: got [$2], want [$3]"; fail=1; }; }
fn() { sed -n "/^$1() {/,/^}/p" "$ROOT/$2"; }
W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT

# 1. the password file: checked at deploy only (stop and undeploy must not depend on it), refused when the server would refuse it
accepts() { # action file -> yes|no
  ( eval "$(fn check_root_password_file _functions.sh)"; echo_error() { :; }
    ACTION="$1" DEPLOYMENT_ROOT_PASSWORD_FILE="$2"; check_root_password_file; echo yes ) 2>/dev/null | grep -q yes && echo yes || echo no
}
printf 'a-password\n' > "$W/ok"; : > "$W/empty"; printf '\n\n' > "$W/blank"; head -c 1025 /dev/zero | tr '\0' a > "$W/big"
printf 'x' > "$W/unreadable"; chmod 000 "$W/unreadable"
check "deploy: good file" "$(accepts deploy "$W/ok")" yes
check "deploy: none asked" "$(accepts deploy "")" yes
for f in missing empty blank big unreadable; do
  [ "$f" = unreadable ] && [ "$(id -u)" = 0 ] && continue
  check "deploy: $f file" "$(accepts deploy "$W/$f")" no
done
check "deploy: ignored when the setup is skipped" "$(DEPLOYMENT_SKIP_ACCOUNT_SETUP=true accepts deploy "$W/missing")" yes
check "deploy: ignored in developer mode" "$(DEPLOYMENT_DEV_ENABLED=true accepts deploy "$W/missing")" yes
for a in start stop restart undeploy; do check "$a: a removed file does not matter" "$(accepts "$a" "$W/missing")" yes; done

# 2. dropping the data drops the generated password: the server refuses to write over an old one
mkdir -p "$W/i/gatein/data/bootstrap"; echo old > "$W/i/gatein/data/bootstrap/root-password"
( eval "$(fn do_drop_data _functions.sh)"; echo_info() { :; }
  DEPLOYMENT_DIR="$W/i" DEPLOYMENT_DATA_DIR=gatein/data DEPLOYMENT_CODEC_DIR=gatein/codec; do_drop_data )
check "drop data removes the password file" "$([ -e "$W/i/gatein/data/bootstrap" ] && echo kept || echo gone)" gone

# 3. a dataset never carries it
grep -qF 'rm -rf "${_dumpdir:?}/exo/bootstrap"' <(fn do_dump_dataset _functions.sh; sed -n '/^do_dump_dataset(){/,/^}/p' "$ROOT/_functions.sh") \
  || { echo "FAIL: the dataset dump keeps exo/bootstrap"; fail=1; }

# 4. developer mode skips the bootstrap: the start says nothing about root
out="$( eval "$(fn do_display_root_password _functions_plf.sh)"; echo_info() { echo "$*"; }; curl() { echo CURL; }
        DEPLOYMENT_DIR="$W/i" DEPLOYMENT_DATA_DIR=gatein/data DEPLOYMENT_HTTP_PORT=1 EXO_ROOT_PASSWORD_RANDOM=true DEPLOYMENT_DEV_ENABLED=true
        do_display_root_password 2>&1 )"
check "developer mode: silent" "$out" ""

# 5. every Tomcat setenv-local template passes both options
for t in "$ROOT"/etc/plf/*setenv-local.sh.j2; do
  for v in EXO_ROOT_PASSWORD_RANDOM EXO_ROOT_PASSWORD_FILE; do
    grep -q "^\[ -z \$$v \] && $v=\"{{ DEPLOYMENT_${v#EXO_} }}\"" "$t" || { echo "FAIL: $(basename "$t") does not render $v"; fail=1; }
  done
done

[ "$fail" -eq 0 ] && echo "root_password_review: ok" || { echo "root_password_review: FAILED"; exit 1; }
