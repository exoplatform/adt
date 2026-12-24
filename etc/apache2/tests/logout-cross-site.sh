#!/bin/bash
# /do-logout is public: a link on another site must not sign the user out. The Require line is read from
# frontend.include.j2 and run on a private httpd (core modules only).
#
#   etc/apache2/tests/logout-cross-site.sh        (needs httpd or apache2, and curl)
set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEMPLATE="$HERE/../includes/frontend.include.j2"
HTTPD="$(command -v httpd || command -v apache2 || true)"
[ -n "$HTTPD" ] || { echo "SKIP: no httpd/apache2"; exit 0; }
MODS="$(dirname "$(find /usr/lib64/httpd /usr/lib/apache2 /usr/lib/httpd -name mod_authz_core.so 2>/dev/null | head -1)")"
[ -d "$MODS" ] || { echo "SKIP: modules directory not found"; exit 0; }

RULE="$(sed -n '/<Location \/do-logout>/,/<\/Location>/p' "$TEMPLATE" | grep -E '^ *Require ')"
[ -n "$RULE" ] || { echo "FAIL: no Require line in <Location /do-logout>"; exit 1; }

W="$(mktemp -d)"; trap 'kill "$(cat "$W/httpd.pid" 2>/dev/null)" 2>/dev/null; rm -rf "$W"' EXIT
mkdir -p "$W/www" "$W/logs"; echo ok > "$W/www/index.html"
PORT=18142
cat > "$W/httpd.conf" <<CONF
ServerRoot "$W"
ServerName localhost
Listen 127.0.0.1:$PORT
PidFile "$W/httpd.pid"
ErrorLog "$W/logs/error.log"
LoadModule mpm_event_module $MODS/mod_mpm_event.so
LoadModule unixd_module $MODS/mod_unixd.so
LoadModule authz_core_module $MODS/mod_authz_core.so
LoadModule dir_module $MODS/mod_dir.so
LoadModule log_config_module $MODS/mod_log_config.so
DocumentRoot "$W/www"
<Directory "$W/www">
$RULE
</Directory>
CONF
prune_modules "$W/httpd.conf"
"$HTTPD" -f "$W/httpd.conf" -t >/dev/null 2>&1 || { echo "FAIL: the rule does not parse"; "$HTTPD" -f "$W/httpd.conf" -t; exit 1; }
"$HTTPD" -f "$W/httpd.conf" 2>/dev/null; sleep 1

fail=0
expect() { # want label curl-args...
  local want="$1" label="$2" got; shift 2
  got="$(curl -s -o /dev/null -w '%{http_code}' --max-time 3 "$@" "http://127.0.0.1:$PORT/")"
  [ "$got" = "$want" ] || { echo "FAIL $label: got $got, want $want"; fail=1; }
}
expect 403 "from another site"  -H "Sec-Fetch-Site: cross-site"
expect 403 "from a deployed instance" -H "Sec-Fetch-Site: same-site"
expect 200 "from the dashboard" -H "Sec-Fetch-Site: same-origin"
expect 200 "typed or bookmarked" -H "Sec-Fetch-Site: none"
expect 200 "a client without the header"
[ "$fail" -eq 0 ] && echo "logout-cross-site: ok" || { echo "logout-cross-site: FAILED"; exit 1; }
