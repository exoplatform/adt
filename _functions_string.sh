#!/bin/bash -eu

# Don't load it several times
set +u
${_FUNCTIONS_STRING_LOADED:-false} && return
set -u

# if the script was started from the base directory, then the
# expansion returns a period
if test "${SCRIPT_DIR}" == "."; then
  SCRIPT_DIR="$PWD"
# if the script was not called with an absolute path, then we need to add the
# current working directory to the relative path of the script
elif test "${SCRIPT_DIR:0:1}" != "/"; then
  SCRIPT_DIR="$PWD/${SCRIPT_DIR}"
fi

# #############################################################################
# Load shared functions
# #############################################################################
source "${SCRIPT_DIR}/_functions_core.sh"

# Escapes a value for the inside of a double-quoted bash string: \ " $ and the backtick get a backslash. What is written as
# NAME="$(dq_escape "$value")" and sourced later stays data, whatever the value holds (a CI parameter, a field read from a remote
# repository).
dq_escape() {
  local _v=$1
  _v=${_v//\\/\\\\}
  _v=${_v//\"/\\\"}
  _v=${_v//\$/\\\$}
  _v=${_v//\`/\\\`}
  printf '%s' "${_v}"
}

# Converts $1 in upper case
toupper() {
  echo "$1" | tr '[:lower:]' '[:upper:]'
}

# Converts $1 in lower case
tolower() {
  echo "$1" | tr '[:upper:]' '[:lower:]'
}

# $1 : scheme : http, ..
# $2 : host
# $3 : port
# $4 : path
do_build_url() {
  if [ $# -lt 4 ]; then
    echo_error "Not enough parameters for function do_build_url !"
    exit 1;
  fi

  #
  # Function parameters
  #
  local _scheme="$1";
  shift;
  local _host="$1";
  shift;
  local _port="$1";
  shift;
  local _path="$1";
  shift;

  local _result="${_scheme}://${_host}";
  if [ "$_port" == "80" ]; then
    _result="${_result}${_path}";
  else
    _result="${_result}:${_port}${_path}";
  fi

  echo ${_result}
}

# $1 : string length (default: 12)
getrandomstring() {
  cat /dev/urandom | tr -dc '[:alpha:][0-9]' | fold -w ${1:-12} | head -n 1
}

# $1 : url 
getdomainfromUrl() {
  echo "$1" | sed -E 's|^[a-z]+://||; s|:.*||; s|/.*||'
}

# $1: length
# $2: salt
# $3: fqdn
fqdn_rand_string() {
  local length="$1"
  local salt="$2"
  local fqdn="$3"
  local seed="${fqdn}-${salt}"

  # Compute a SHA-256 hash and convert to base64 for a diverse charset
  local hash
  hash=$(echo -n "$seed" | sha256sum | awk '{print $1}')
  local b64
  b64=$(echo -n "$hash" | xxd -r -p | base64 | tr -d '=' | tr '/+' 'AB')

  echo "${b64:0:$length}"
}

# #############################################################################
# Env var to not load it several times
_FUNCTIONS_STRING_LOADED=true
echo_debug "_functions_string.sh Loaded"