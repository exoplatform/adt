#!/bin/bash
# DEPLOYMENT_ROOT_PASSWORD_RANDOM gives the root account a random password at the first start (Meeds-io/portal accountsetup.root.password.random).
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

for pair in "etc/plf/setenv-customize.sh CATALINA_OPTS" "etc/plf/standalone-customize.conf JAVA_OPTS"; do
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

# both rendered templates carry the same default
for t in etc/plf/setenv-local.sh.j2 etc/plf/standalone-local.conf.j2; do
  grep -q 'EXO_ROOT_PASSWORD_RANDOM="{{ DEPLOYMENT_ROOT_PASSWORD_RANDOM }}"' "$ROOT/$t" || { echo "FAIL: $t does not render DEPLOYMENT_ROOT_PASSWORD_RANDOM"; fail=1; }
done
# the instance descriptor is pinned to master by tests/descriptor_test.sh: the option is not added to it
grep -q 'configurable_env_var "DEPLOYMENT_ROOT_PASSWORD_RANDOM" false' "$ROOT/_functions.sh" || { echo "FAIL: the default is not false"; fail=1; }

[ "$fail" -eq 0 ] && echo "root_password_random: ok" || { echo "root_password_random: FAILED"; exit 1; }
