#!/bin/bash
# DEPLOYMENT_ROOT_PASSWORD_RANDOM gives the root account a random password at the first start (Meeds-io/portal accountsetup.root.password.random), 8.0+ only.
# Backward compatibility: an instance that does not ask for it, or one whose setenv-local was rendered before the option existed
# (EXO_ROOT_PASSWORD_RANDOM unset), starts with exactly the same JVM options as before. The value is true or false, nothing else.
# The blocks are taken from the real files, so this tests what runs.
#
#   tests/root_password_random_test.sh
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(dirname "$HERE")"
fail=0
check() { [ "$2" = "$3" ] || { echo "FAIL: $1: got [$2], want [$3]"; fail=1; }; }

block() { # file -> the lines from the marker comment to the closing fi
  awk '/^# Random root password at the first start/{p=1;next} /^# Skip register form|^# PLF 4.1|^# Email|^# Push notification/{if(p)exit} p{print}' "$1"
}
opts() { # file var-name value-or-UNSET -> the options the block adds, run by sh as the customize scripts are
  local f="$1" var="$2" val="$3" snippet
  snippet="$(block "$f")"
  [ -n "$snippet" ] || { echo "NOBLOCK"; return; }
  if [ "$val" = UNSET ]; then
    sh -c "$var='base'; $snippet; printf %s \"\$$var\""
  else
    sh -c "EXO_ROOT_PASSWORD_RANDOM='$val'; $var='base'; $snippet; printf %s \"\$$var\""
  fi
}
optsfile() { # file var-name value-or-UNSET (EXO_ROOT_PASSWORD_FILE)
  local f="$1" var="$2" val="$3" snippet; snippet="$(block "$f")"
  if [ "$val" = UNSET ]; then sh -c "$var='base'; $snippet; printf %s \"\$$var\""
  else sh -c "EXO_ROOT_PASSWORD_FILE='$val'; $var='base'; $snippet; printf %s \"\$$var\""; fi
}

for pair in "etc/plf/setenv-customize.sh CATALINA_OPTS"; do # 8.0+ is Tomcat only
  set -- $pair; f="$ROOT/$1"; var="$2"
  check "$1 unset keeps the options"      "$(opts "$f" "$var" UNSET)"  "base"
  check "$1 false keeps the options"      "$(opts "$f" "$var" false)"  "base"
  check "$1 empty keeps the options"      "$(opts "$f" "$var" '')"     "base"
  check "$1 garbage keeps the options"    "$(opts "$f" "$var" 'true;id')" "base"
  check "$1 true adds the property"       "$(opts "$f" "$var" true)"   "base -Daccountsetup.root.password.random=true"
  check "$1 no password file keeps the options"  "$(optsfile "$f" "$var" UNSET)" "base"
  check "$1 empty password file keeps the options" "$(optsfile "$f" "$var" '')" "base"
  check "$1 a password file adds its path only"  "$(optsfile "$f" "$var" /srv/s/root.pw)" "base -Daccountsetup.root.password.file=/srv/s/root.pw"
done

# the rendered template carries the default
for t in etc/plf/setenv-local.sh.j2; do
  grep -q 'EXO_ROOT_PASSWORD_RANDOM="{{ DEPLOYMENT_ROOT_PASSWORD_RANDOM }}"' "$ROOT/$t" || { echo "FAIL: $t does not render DEPLOYMENT_ROOT_PASSWORD_RANDOM"; fail=1; }
done
# the instance descriptor is pinned to master by tests/descriptor_test.sh: the option is not added to it
default() { # version [value] -> DEPLOYMENT_ROOT_PASSWORD_RANDOM after the block that sets it
  ( SCRIPT_DIR="$ROOT"; ADT_DEBUG=false; source "$ROOT/_functions_core.sh"
    eval "$(sed -n -e '/^supports_root_password_bootstrap() {/,/^}/p' -e '/^starts_from_empty_data() {/,/^}/p' "$ROOT/_functions.sh")"
    ADT_CONF_DIR="$ROOT/tests" INSTANCE_KEY=no-such-instance ACCEPTANCE_HOST=localhost; [ -n "${DEPLOYED:-}" ] && ADT_CONF_DIR="$ROOT" INSTANCE_KEY=README ACCEPTANCE_HOST=md
    export PRODUCT_VERSION="$1" DEPLOYMENT_SKIP_ACCOUNT_SETUP="${SKIP:-false}" DEPLOYMENT_MODE="${MODE:-NO_DATA}"; unset DEPLOYMENT_ROOT_PASSWORD_RANDOM; [ $# -gt 1 ] && export DEPLOYMENT_ROOT_PASSWORD_RANDOM="$2"
    eval "$(sed -n '/# A new 8.0+ instance gets a random root password/,/^      fi$/p' "$ROOT/_functions.sh")" >/dev/null
    echo "$DEPLOYMENT_ROOT_PASSWORD_RANDOM" )
}
check "8.0 defaults to random"      "$(default 8.0.0)" "true"
check "9.0 defaults to random"      "$(default 9.0.x-SNAPSHOT)" "true"
check "7.3 defaults to no random"   "$(default 7.3.0)" "false"
check "8.0 can turn it off"         "$(default 8.0.0 false)" "false"
check "empty is the default"        "$(default 8.0.0 "")" "true"
check "kept data: no random"        "$(MODE=KEEP_DATA DEPLOYED=1 default 8.0.0)" "false"
check "first deploy, KEEP_DATA"     "$(MODE=KEEP_DATA default 8.0.0)" "true"
check "restored data: no random"    "$(MODE=RESTORE_DATASET default 8.0.0)" "false"
check "skipped setup: no random"    "$(SKIP=true default 8.0.0)" "false"

# 8.0+ only: older versions drop both options with a warning, newer ones keep them
limit() { # version random file -> "random|file|warned"
  ( SCRIPT_DIR="$ROOT"; ADT_DEBUG=false; source "$ROOT/_functions_core.sh"
    eval "$(sed -n -e '/^supports_root_password_bootstrap() {/,/^}/p' -e '/^restrict_root_password_options() {/,/^}/p' "$ROOT/_functions.sh")"
    echo_warn() { warned=yes; }; echo_info() { :; }; warned=no
    export PRODUCT_VERSION="$1" DEPLOYMENT_ROOT_PASSWORD_RANDOM="$2" DEPLOYMENT_ROOT_PASSWORD_FILE="$3"
    restrict_root_password_options >/dev/null
    echo "$DEPLOYMENT_ROOT_PASSWORD_RANDOM|$DEPLOYMENT_ROOT_PASSWORD_FILE|$warned" )
}
for v in 8.0.0 8.0.x-SNAPSHOT 8.0.0-MLT 9.0.0 10.1.0; do check "$v keeps the options" "$(limit "$v" true /p)" "true|/p|no"; done
for v in 7.3.0 7.3.x-SNAPSHOT 6.5.0 5.3.0 1.0.0; do
  check "$v drops random" "$(limit "$v" true "")" "false||yes"
  check "$v drops the file" "$(limit "$v" false /p)" "false||yes"
  check "$v silent when not asked" "$(limit "$v" false "")" "false||no"
done
grep -qE '^      restrict_root_password_options$' "$ROOT/_functions.sh" || { echo "FAIL: the version limit is not applied"; fail=1; }

[ "$fail" -eq 0 ] && echo "root_password_random: ok" || { echo "root_password_random: FAILED"; exit 1; }
