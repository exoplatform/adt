#!/bin/bash
# The identifiers a deployment starts from (PRODUCT_NAME, PRODUCT_VERSION, INSTANCE_ID, the Apache alias and the domain) are
# checked with validate_value where they enter (_functions.sh). They end up in file names, in the Apache and logrotate
# configuration rendered by Jinja (not quoted for them), in sed expressions and on the command line of sudo: a newline in the
# alias adds a directive to a virtual host that Apache reads as root. The patterns are taken from the source, so this tests what runs.
#
#   tests/validate_value_test.sh
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(dirname "$HERE")"
fail=0

pattern() { grep -m1 -E "^[[:space:]]*validate_value $1 " "$ROOT/_functions.sh" | sed -E "s/^[^']*'([^']+)'.*/\1/"; }
accepts() { # var pattern value -> 0 when validate_value lets it through
  ( SCRIPT_DIR="$ROOT"; ADT_DEBUG=false; source "$ROOT/_functions_core.sh"; set -u
    echo_error() { :; }
    V="$3"; export V
    eval "$1=\$V"
    validate_value "$1" "$2" "test" ) >/dev/null 2>&1
}
expect() { # var want(yes|no) value
  local pat; pat="$(pattern "$1")"
  [ -n "$pat" ] || { echo "FAIL: no validate_value $1 in _functions.sh"; fail=1; return; }
  if accepts "$1" "$pat" "$3"; then got=yes; else got=no; fi
  [ "$got" = "$2" ] || { echo "FAIL: $1 [$(printf '%q' "$3")]: $got, want $2"; fail=1; }
}

for v in plf plfent plfentrial meeds exo plfsales plf-7_3 A1; do expect PRODUCT_NAME yes "$v"; done
for v in 'x$(id)' 'a b' 'a;b' 'a"b' 'a`id`' '../x' 'a/b' $'a\nb' $'plf\n' "a'b" '1plf' '-plf' '_plf' "$(printf 'a%.0s' {1..60})"; do expect PRODUCT_NAME no "$v"; done

for v in 7.3.x-SNAPSHOT 6.5.0-RC01 7.2.0-MLT 7.0.0-20260101 7.3.0-M12 develop 7.3.x-feature-foo.bar-SNAPSHOT 1.0+build5; do expect PRODUCT_VERSION yes "$v"; done
for v in '7.3$(touch x)' '7.3;id' '7 3' '7.3"' '7.3`id`' '../../etc' '7/3' $'7.3\n' $'7.3\nX' '.7' '-7' '7.3|id' '7.3&id' '7.3>x' "$(printf '7%.0s' {1..90})"; do expect PRODUCT_VERSION no "$v"; done

for v in 1 mlt qa-2 test.1 a_b team-x; do expect INSTANCE_ID yes "$v"; done
for v in 'x$(touch y)' 'a b' 'a/b' '../a' $'a\nb' 'a;b' 'a"b' '.a' '-a' 'a`b`' "$(printf 'a%.0s' {1..50})"; do expect INSTANCE_ID no "$v"; done

for v in try.exoplatform.com acc-1.exoplatform.org a.b A1 x-y.z.example.org; do expect DEPLOYMENT_APACHE_VHOST_ALIAS yes "$v"; done
for v in $'a.example.org\nErrorLog "|/bin/sh -c x"' $'a.example.org\nRequire all granted' 'a.example.org Require all granted' 'a b.example.org' 'a/b' '../a' 'a;b' 'a.example.org;' '.a.com' '-a.com' 'a.com-' 'a.com.' $'a.com\n' 'a$(id).com' 'a"b.com' '*.com'; do expect DEPLOYMENT_APACHE_VHOST_ALIAS no "$v"; done
for v in exoplatform.org meeds.io example.com; do expect INSTANCE_DOMAIN yes "$v"; done
for v in $'x.org\nrm' 'x y' 'x/y' '../x' 'x;y'; do expect INSTANCE_DOMAIN no "$v"; done

# the port prefix is evaluated arithmetically by bash, the dataset name and target are words of rm, tar, rsync and ssh
for v in 80 8 443; do expect DEPLOYMENT_PORT_PREFIX yes "$v"; done
for v in 'a[$(id)]' '8 0' 'x' '8+1' '1234'; do expect DEPLOYMENT_PORT_PREFIX no "$v"; done
for v in plf-7.3.x CURRENT my_dataset.v2 meeds-develop; do expect DS_FILENAME yes "$v"; done
for v in '../x' 'a/b' 'a b' '-rf' '*' 'a$(id)'; do expect DS_FILENAME no "$v"; done
for v in acc02.exoplatform.org prdacc@acc03.exoplatform.org; do expect DS_TARGET_SERVER yes "$v"; done
for v in '-e@x' '-e sh' 'host -e sh' 'a@-oProxyCommand=id' 'host:/etc' 'a;b'; do expect DS_TARGET_SERVER no "$v"; done

# boolean parameters are run as commands ('if ${X}'): initialize_product_settings must refuse anything but true/false
booleans() ( SCRIPT_DIR="$ROOT"; ADT_DEBUG=false; source "$ROOT/_functions_core.sh"; source "$ROOT/_functions.sh" >/dev/null 2>&1
             echo_error() { :; }; export "$1=$2"; validate_ci_booleans ) >/dev/null 2>&1
for v in true false ""; do booleans DEPLOYMENT_CHAT_ENABLED "$v" || { echo "FAIL: boolean [$v] refused"; fail=1; }; done
for n in DEPLOYMENT_CHAT_ENABLED DEPLOYMENT_CHAT_EMBEDDED DEPLOYMENT_DEBUG_EXPOSE_PORT DEPLOYMENT_SKIP_REGISTER; do
  for v in id 'id -un' 'TRUE'; do booleans "$n" "$v" && { echo "FAIL: $n [$v] accepted"; fail=1; }; done
done

# and initialize_product_settings, where the CI parameters enter, does call it
out="$( SCRIPT_DIR="$ROOT"; ADT_DEBUG=false; source "$ROOT/_functions_core.sh"; source "$ROOT/_functions.sh" >/dev/null 2>&1
        echo_error() { echo "$*"; }; export ACTION=deploy DEPLOYMENT_CHAT_ENABLED=id; initialize_product_settings 2>&1 )"
case "$out" in *"DEPLOYMENT_CHAT_ENABLED is not valid"*) ;; *) echo "FAIL: initialize_product_settings accepts a boolean that is a command"; fail=1;; esac

for v in true false; do expect DEPLOYMENT_ROOT_PASSWORD_RANDOM yes "$v"; done
for v in True 1 yes 'true;id' 'true false' $'true\nx' 'x$(id)' 'true"'; do expect DEPLOYMENT_ROOT_PASSWORD_RANDOM no "$v"; done

for v in /srv/secrets/root-password /etc/adt/root.pw /a; do expect DEPLOYMENT_ROOT_PASSWORD_FILE yes "$v"; done
for v in relative/path ../x '/a b' '/a;id' '/a$(id)' '/a"b' $'/a\nb' "/a'b" '/a`id`' '/a|b' "/$(printf 'a%.0s' {1..210})"; do expect DEPLOYMENT_ROOT_PASSWORD_FILE no "$v"; done

# an empty value is not this function's business (the callers say elsewhere when a variable is required)
for var in PRODUCT_VERSION INSTANCE_ID DEPLOYMENT_APACHE_VHOST_ALIAS INSTANCE_DOMAIN DEPLOYMENT_ROOT_PASSWORD_RANDOM DEPLOYMENT_ROOT_PASSWORD_FILE; do expect "$var" yes ""; done

# the stop itself: a refused value exits and says which variable
out="$( SCRIPT_DIR="$ROOT"; ADT_DEBUG=false; source "$ROOT/_functions_core.sh"; set -u; INSTANCE_ID='a b'
        validate_value INSTANCE_ID "$(pattern INSTANCE_ID)" "letters"; echo reached )"
case "$out" in *reached*) echo "FAIL: validate_value did not stop"; fail=1;; esac
case "$out" in *INSTANCE_ID*) ;; *) echo "FAIL: the message does not name the variable: $out"; fail=1;; esac

[ "$fail" -eq 0 ] && echo "validate_value: ok" || { echo "validate_value: FAILED"; exit 1; }
