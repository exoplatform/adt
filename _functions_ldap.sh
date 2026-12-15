#!/bin/bash -eu

# Don't load it several times
set +u
${_FUNCTIONS_LDAP_LOADED:-false} && return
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

do_get_ldap_settings() {  
  if [ "${DEPLOYMENT_LDAP_ENABLED}" == "false" ] || [ "${USER_DIRECTORY}" != "LDAP" ]; then
    return;
  fi
  env_var DEPLOYMENT_LDAP_CONTAINER_NAME "${INSTANCE_KEY}_ldap"
}

#
# Drops all Ldap data used by the instance.
#
do_drop_ldap_data() {
  echo_info "Dropping ldap data ..."
  if [ "${DEPLOYMENT_LDAP_ENABLED}" == "true" ] && [ "${USER_DIRECTORY}" == "LDAP" ]; then
    echo_info "Drops Ldap container ${DEPLOYMENT_LDAP_CONTAINER_NAME} ..."
    delete_docker_container ${DEPLOYMENT_LDAP_CONTAINER_NAME}
    delete_docker_volume ${DEPLOYMENT_LDAP_CONTAINER_NAME}_slapd_data
    delete_docker_volume ${DEPLOYMENT_LDAP_CONTAINER_NAME}_slapd_conf
    # volumes of the former dinkel/openldap image
    delete_docker_volume ${DEPLOYMENT_LDAP_CONTAINER_NAME}_data
    delete_docker_volume ${DEPLOYMENT_LDAP_CONTAINER_NAME}_conf
    echo_info "Done."
    echo_info "Ldap data dropped"
  else
    echo_info "Skip Drops Ldap container ..."
  fi
}

do_stop_ldap() {
  echo_info "Stopping Ldap ..."
  if [ "${DEPLOYMENT_LDAP_ENABLED}" == "false" ] || [ "${USER_DIRECTORY}" != "LDAP" ]; then
    echo_info "Ldap wasn't specified, skiping its server container shutdown"
    return
  fi
  ensure_docker_container_stopped ${DEPLOYMENT_LDAP_CONTAINER_NAME}
  echo_info "Ldap container ${DEPLOYMENT_LDAP_CONTAINER_NAME} stopped."
}

do_create_ldap() {
    ${DOCKER_CMD} volume create --name ${DEPLOYMENT_LDAP_CONTAINER_NAME}_slapd_data
    ${DOCKER_CMD} volume create --name ${DEPLOYMENT_LDAP_CONTAINER_NAME}_slapd_conf
}

do_start_ldap() {
  echo_info "Starting Ldap..."
  if [ "${DEPLOYMENT_LDAP_ENABLED}" == "false" ] || [ "${USER_DIRECTORY}" != "LDAP" ]; then
    echo_info "Ldap not specified, skiping its server container startup"
    return
  fi

  echo_info "Starting Ldap container ${DEPLOYMENT_LDAP_CONTAINER_NAME} based on image ${DEPLOYMENT_LDAP_IMAGE}:${DEPLOYMENT_LDAP_IMAGE_VERSION}"

  # Ensure there is no container with the same name
  delete_docker_container ${DEPLOYMENT_LDAP_CONTAINER_NAME}

  # The volumes of the former dinkel/openldap image (_conf and _data) cannot be read by osixia/openldap: it would skip
  # its bootstrap, fail on the old config and exit. The new image has its own volume names, the old ones are dropped.
  delete_docker_volume ${DEPLOYMENT_LDAP_CONTAINER_NAME}_conf
  delete_docker_volume ${DEPLOYMENT_LDAP_CONTAINER_NAME}_data

  # osixia/openldap v2 only takes a hashed root password (the clear one goes through stdin, not argv)
  local ldap_root_password_hash
  ldap_root_password_hash=$(printf '%s' "${USER_DIRECTORY_ADMIN_PASSWORD}" | ${DOCKER_CMD} run --rm -i ${DEPLOYMENT_LDAP_IMAGE}:${DEPLOYMENT_LDAP_IMAGE_VERSION} run -- openldap-ctl password hash --stdin | tail -1)
  if [ -z "${ldap_root_password_hash}" ]; then
    echo_error "Cannot hash the Ldap admin password"
    exit 1
  fi

  # The image listens on 3890. The LDIF files of ~/.eXo/Platform/LDAP are loaded at the first start only
  ${DOCKER_CMD} run \
    -d \
    -p "${DEPLOYMENT_LDAP_PORT}:3890" \
    -e OPENLDAP_BOOTSTRAP_ORGANIZATION=eXo \
    -e OPENLDAP_BOOTSTRAP_SUFFIX="${USER_DIRECTORY_BASE_DN}" \
    -e OPENLDAP_BOOTSTRAP_DATA_ROOT_PASSWORD_HASHED="${ldap_root_password_hash}" \
    -v ${HOME}/.eXo/Platform/LDAP/:/container/services/openldap-bootstrap/assets/ldif/data/custom:ro \
    -v ${DEPLOYMENT_LDAP_CONTAINER_NAME}_slapd_conf:/etc/openldap/slapd.d \
    -v ${DEPLOYMENT_LDAP_CONTAINER_NAME}_slapd_data:/var/lib/openldap/openldap-data \
    --name ${DEPLOYMENT_LDAP_CONTAINER_NAME} ${DEPLOYMENT_LDAP_IMAGE}:${DEPLOYMENT_LDAP_IMAGE_VERSION}
  echo_info "${DEPLOYMENT_LDAP_CONTAINER_NAME} container started"  

  check_ldap_availability
}

check_ldap_availability() {
  echo_info "Waiting for Ldap availability on port ${DEPLOYMENT_LDAP_PORT}"
  local count=0
  local try=600
  local wait_time=1
  local RET=-1

  while [ $count -lt $try -a $RET -ne 0 ]; do
    count=$(( $count + 1 ))
    set +e

    # No point to wait if the container exited (bad config, unreadable LDIF ...): show why
    if [ "$(${DOCKER_CMD} inspect -f '{{.State.Running}}' ${DEPLOYMENT_LDAP_CONTAINER_NAME} 2>/dev/null)" == "false" ]; then
      echo_error "Ldap container ${DEPLOYMENT_LDAP_CONTAINER_NAME} exited, last log lines:"
      ${DOCKER_CMD} logs --tail 20 ${DEPLOYMENT_LDAP_CONTAINER_NAME} 2>&1
      exit 1
    fi

    curl -s -q --max-time ${wait_time} ldap://localhost:${DEPLOYMENT_LDAP_PORT}  > /dev/null
    RET=$?
    if [ $RET -ne 0 ]; then
      [ $(( ${count} % 10 )) -eq 0 ] && echo_info "Ldap not yet available (${count} / ${try})..."    
      echo -n "."
      sleep $wait_time
    fi
    set -e
  done
  if [ $count -eq $try ]; then
    echo_error "Ldap ${DEPLOYMENT_LDAP_CONTAINER_NAME} not available after $(( ${count} * ${wait_time}))s"
    exit 1
  fi
  echo_info "Ldap ${DEPLOYMENT_LDAP_CONTAINER_NAME} up and available"
}

# #############################################################################
# Env var to not load it several times
_FUNCTIONS_LDAP_LOADED=true
echo_debug "_function_ldap.sh Loaded"