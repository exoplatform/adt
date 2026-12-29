#!/bin/bash -eu

# Don't load it several times
set +u
${_FUNCTIONS_JITSI_LOADED:-false} && return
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

do_get_jitsi_settings() {
  if [ "${DEPLOYMENT_JITSI_ENABLED}" == "false" ]; then
    return;
  fi
  env_var DEPLOYMENT_JITSI_CALL_CONTAINER_NAME "${INSTANCE_KEY}_jitsi_call"
  env_var DEPLOYMENT_JITSI_WEB_CONTAINER_NAME "${INSTANCE_KEY}_jitsi_web"
  env_var DEPLOYMENT_JITSI_PROSODY_CONTAINER_NAME "${INSTANCE_KEY}_jitsi_prosody"
  env_var DEPLOYMENT_JITSI_JICOFO_CONTAINER_NAME "${INSTANCE_KEY}_jitsi_jicofo"
  env_var DEPLOYMENT_JITSI_JVB_CONTAINER_NAME "${INSTANCE_KEY}_jitsi_jvb"
  env_var DEPLOYMENT_JITSI_JIBRI_CONTAINER_NAME "${INSTANCE_KEY}_jitsi_jibri"
  env_var DEPLOYMENT_JITSI_EXCALIDRAW_BACKEND_CONTAINER_NAME "${INSTANCE_KEY}_jitsi_excalidraw_backend"
  env_var DEPLOYMENT_JITSI_NETWORK_NAME "$(tolower "${INSTANCE_KEY}").jitsi"
}

#
# Drops all Jitsi data used by the instance.
#
do_drop_jitsi_data() {
  echo_info "Dropping Jitsi data..."
  if ${DEPLOYMENT_JITSI_ENABLED}; then
    echo_info "Dropping Jitsi docker network ${DEPLOYMENT_JITSI_NETWORK_NAME}..."
    delete_docker_network ${DEPLOYMENT_JITSI_NETWORK_NAME}
    echo_info "Dropping Jitsi call container ${DEPLOYMENT_JITSI_CALL_CONTAINER_NAME}..."
    delete_docker_container ${DEPLOYMENT_JITSI_CALL_CONTAINER_NAME}
    echo_info "Dropping Jitsi web container ${DEPLOYMENT_JITSI_WEB_CONTAINER_NAME}..."
    delete_docker_container ${DEPLOYMENT_JITSI_WEB_CONTAINER_NAME}
    echo_info "Dropping Jitsi prosody container ${DEPLOYMENT_JITSI_PROSODY_CONTAINER_NAME}..."
    delete_docker_container ${DEPLOYMENT_JITSI_PROSODY_CONTAINER_NAME}
    echo_info "Dropping Jitsi jicofo container ${DEPLOYMENT_JITSI_JICOFO_CONTAINER_NAME}..."
    delete_docker_container ${DEPLOYMENT_JITSI_JICOFO_CONTAINER_NAME}
    echo_info "Dropping Jitsi jvb container ${DEPLOYMENT_JITSI_JVB_CONTAINER_NAME}..."
    delete_docker_container ${DEPLOYMENT_JITSI_JVB_CONTAINER_NAME}
    echo_info "Dropping Jitsi jibri container ${DEPLOYMENT_JITSI_JIBRI_CONTAINER_NAME}..."
    delete_docker_container ${DEPLOYMENT_JITSI_JIBRI_CONTAINER_NAME}
    echo_info "Dropping Jitsi excalidraw backend container ${DEPLOYMENT_JITSI_EXCALIDRAW_BACKEND_CONTAINER_NAME}..."
    delete_docker_container ${DEPLOYMENT_JITSI_EXCALIDRAW_BACKEND_CONTAINER_NAME}
    echo_info "Done."
    echo_info "Jitsi data dropped"
  else
    echo_info "Skipping Jitsi container removal..."
  fi
}

do_create_jitsi() {
  if ${DEPLOYMENT_JITSI_ENABLED}; then
    echo_info "Creating the Jitsi Docker network ${DEPLOYMENT_JITSI_NETWORK_NAME}..."
    create_docker_network ${DEPLOYMENT_JITSI_NETWORK_NAME}
  fi
}

do_stop_jitsi() {
  echo_info "Stopping Jitsi..."
  if [ "${DEPLOYMENT_JITSI_ENABLED}" == "false" ]; then
    echo_info "Jitsi not enabled, skipping its containers shutdown"
    return
  fi
  ensure_docker_container_stopped ${DEPLOYMENT_JITSI_CALL_CONTAINER_NAME}
  echo_info "Jitsi container ${DEPLOYMENT_JITSI_CALL_CONTAINER_NAME} stopped."
  ensure_docker_container_stopped ${DEPLOYMENT_JITSI_WEB_CONTAINER_NAME}
  echo_info "Jitsi container ${DEPLOYMENT_JITSI_WEB_CONTAINER_NAME} stopped."
  ensure_docker_container_stopped ${DEPLOYMENT_JITSI_PROSODY_CONTAINER_NAME}
  echo_info "Jitsi container ${DEPLOYMENT_JITSI_PROSODY_CONTAINER_NAME} stopped."
  ensure_docker_container_stopped ${DEPLOYMENT_JITSI_JICOFO_CONTAINER_NAME}
  echo_info "Jitsi container ${DEPLOYMENT_JITSI_JICOFO_CONTAINER_NAME} stopped."
  ensure_docker_container_stopped ${DEPLOYMENT_JITSI_JVB_CONTAINER_NAME}
  echo_info "Jitsi container ${DEPLOYMENT_JITSI_JVB_CONTAINER_NAME} stopped."
  ensure_docker_container_stopped ${DEPLOYMENT_JITSI_JIBRI_CONTAINER_NAME}
  echo_info "Jitsi container ${DEPLOYMENT_JITSI_JIBRI_CONTAINER_NAME} stopped."
  ensure_docker_container_stopped ${DEPLOYMENT_JITSI_EXCALIDRAW_BACKEND_CONTAINER_NAME}
  echo_info "Jitsi container ${DEPLOYMENT_JITSI_EXCALIDRAW_BACKEND_CONTAINER_NAME} stopped."
  echo_info "Done."
}


# #############################################################################
# Legacy startup — root-based containers (jitsi stable-10888 and earlier)
# jitsi-web nginx listens on 80 (http) / 443 (https)
# #############################################################################
do_start_jitsi_legacy() {
  echo_info "Starting Jitsi..."
  if [ "${DEPLOYMENT_JITSI_ENABLED}" == "false" ]; then
    echo_info "Jitsi not enabled, skipping its containers startup"
    return
  fi
  if [[ "$DEPLOYMENT_JITSI_IMAGE_VERSION" =~ ^stable-([0-9]+) ]]; then
    build_number="${BASH_REMATCH[1]}"
    jitsi_major_version=$(( build_number / 1000 ))
  else
    jitsi_major_version="10" # default latest version
  fi
  evaluate_file_content ${ETC_DIR}/jitsi/jitsi.env.j2 ${DEPLOYMENT_DIR}/jitsi.env
  echo_info "Starting Jitsi call container ${DEPLOYMENT_JITSI_CALL_CONTAINER_NAME} based on image ${DEPLOYMENT_JITSI_IMAGE}:${DEPLOYMENT_JITSI_CALL_IMAGE_VERSION:-latest}"
  # Ensure there is no container with the same name
  delete_docker_container ${DEPLOYMENT_JITSI_CALL_CONTAINER_NAME}
  create_docker_network ${DEPLOYMENT_JITSI_NETWORK_NAME}
  ${DOCKER_CMD} pull ${DEPLOYMENT_JITSI_IMAGE}:${DEPLOYMENT_JITSI_CALL_IMAGE_VERSION:-latest}
  ${DOCKER_CMD} run \
    -d \
    -p "127.0.0.1:${DEPLOYMENT_JITSI_CALL_HTTP_PORT}:80" \
    --env-file ${DEPLOYMENT_DIR}/jitsi.env \
    --network "${DEPLOYMENT_JITSI_NETWORK_NAME}" \
    --memory "${DEPLOYMENT_JITSI_MEM_LIMIT}" \
    --name ${DEPLOYMENT_JITSI_CALL_CONTAINER_NAME} ${DEPLOYMENT_JITSI_IMAGE}:${DEPLOYMENT_JITSI_CALL_IMAGE_VERSION:-latest}
  echo_info "${DEPLOYMENT_JITSI_CALL_CONTAINER_NAME} container started"
  check_jitsi_call_availability

  echo_info "Starting Jitsi prosody container ${DEPLOYMENT_JITSI_PROSODY_CONTAINER_NAME} based on image jitsi/prosody:${DEPLOYMENT_JITSI_IMAGE_VERSION}"
  # Ensure there is no container with the same name
  delete_docker_container ${DEPLOYMENT_JITSI_PROSODY_CONTAINER_NAME}
  ${DOCKER_CMD} run \
    -d \
    --tmpfs /config/data:rw,uid=100,gid=102,mode=0755 \
    --env-file ${DEPLOYMENT_DIR}/jitsi.env \
    --network "${DEPLOYMENT_JITSI_NETWORK_NAME}" \
    --network-alias "xmpp.${DEPLOYMENT_JITSI_NETWORK_NAME}" \
    --restart unless-stopped \
    -h "jitsi-prosody" \
    --health-cmd="timeout 2 /bin/bash -c '</dev/tcp/jitsi-prosody/5222' && timeout 2 /bin/bash -c '</dev/tcp/jitsi-prosody/5280' || exit 1" \
    --health-interval=30s \
    --health-timeout=30s \
    --health-retries=3 \
    --name ${DEPLOYMENT_JITSI_PROSODY_CONTAINER_NAME} jitsi/prosody:${DEPLOYMENT_JITSI_IMAGE_VERSION}
  echo_info "${DEPLOYMENT_JITSI_PROSODY_CONTAINER_NAME} container started"

  echo_info "Starting Jitsi Jicofo container ${DEPLOYMENT_JITSI_JICOFO_CONTAINER_NAME} based on image jitsi/jicofo:${DEPLOYMENT_JITSI_IMAGE_VERSION}"
  # Ensure there is no container with the same name
  delete_docker_container ${DEPLOYMENT_JITSI_JICOFO_CONTAINER_NAME}
  ${DOCKER_CMD} run \
    -d \
    -e JICOFO_MAX_MEMORY="${DEPLOYMENT_JITSI_JICOFO_XMX}" \
    --env-file ${DEPLOYMENT_DIR}/jitsi.env \
    --network "${DEPLOYMENT_JITSI_NETWORK_NAME}" \
    --restart unless-stopped \
    --health-cmd="wget -qO /dev/null http://127.0.0.1:8888/about/health?list_jvb=true || exit 1" \
    --health-interval=30s \
    --health-timeout=30s \
    --health-retries=3 \
    --name ${DEPLOYMENT_JITSI_JICOFO_CONTAINER_NAME} jitsi/jicofo:"${DEPLOYMENT_JITSI_IMAGE_VERSION}"
  echo_info "${DEPLOYMENT_JITSI_JICOFO_CONTAINER_NAME} container started"

  echo_info "Starting Jitsi JVB container ${DEPLOYMENT_JITSI_JVB_CONTAINER_NAME} based on image jitsi/jvb:${DEPLOYMENT_JITSI_IMAGE_VERSION}"
  # Ensure there is no container with the same name
  delete_docker_container ${DEPLOYMENT_JITSI_JVB_CONTAINER_NAME}
  ${DOCKER_CMD} run \
    -d \
    -p "${DEPLOYMENT_JITSI_JVB_PORT}:${DEPLOYMENT_JITSI_JVB_PORT}/udp" \
    -p "127.0.0.1:${DEPLOYMENT_JITSI_JVB_COLIBRI_PORT}:9090" \
    -e VIDEOBRIDGE_MAX_MEMORY="${DEPLOYMENT_JITSI_JVB_XMX}" \
    --env-file ${DEPLOYMENT_DIR}/jitsi.env \
    --network "${DEPLOYMENT_JITSI_NETWORK_NAME}" \
    --network-alias "jvb.${DEPLOYMENT_JITSI_NETWORK_NAME}" \
    --restart unless-stopped \
    --health-cmd="curl --silent --fail http://127.0.0.1:8080/about/health || exit 1" \
    --health-interval=30s \
    --health-timeout=30s \
    --health-retries=3 \
    --name ${DEPLOYMENT_JITSI_JVB_CONTAINER_NAME} jitsi/jvb:"${DEPLOYMENT_JITSI_IMAGE_VERSION}"
  echo_info "${DEPLOYMENT_JITSI_JVB_CONTAINER_NAME} container started"

  echo_info "Starting Jitsi Jibri container ${DEPLOYMENT_JITSI_JIBRI_CONTAINER_NAME} based on image jitsi/jibri:${DEPLOYMENT_JITSI_IMAGE_VERSION}"
  # Ensure there is no container with the same name
  delete_docker_container ${DEPLOYMENT_JITSI_JIBRI_CONTAINER_NAME}
  cp -v ${ETC_DIR}/jitsi/finalize.sh ${DEPLOYMENT_DIR}/finalize.sh
  chmod +x ${DEPLOYMENT_DIR}/finalize.sh
  evaluate_file_content ${ETC_DIR}/jitsi/jibri/jibri.conf.j2 ${DEPLOYMENT_DIR}/jibri.conf
  ${DOCKER_CMD} run \
    -d \
    -v /dev/shm:/dev/shm \
    -v ${DEPLOYMENT_DIR}/jibri.conf:/etc/jitsi/jibri/jibri.conf:ro \
    -v ${DEPLOYMENT_DIR}/finalize.sh:/tmp/finalize.sh \
    --memory "${DEPLOYMENT_JITSI_MEM_LIMIT}" \
    --cap-add SYS_ADMIN \
    --cap-add NET_BIND_SERVICE \
    --device /dev/snd \
    --shm-size=2gb \
    --env-file ${DEPLOYMENT_DIR}/jitsi.env \
    --network "${DEPLOYMENT_JITSI_NETWORK_NAME}" \
    --restart unless-stopped \
    --health-cmd="curl --silent --fail http://127.0.0.1:2222/jibri/api/v1.0/health | jq -e '.status.health.healthStatus == \"HEALTHY\"' || exit 1" \
    --health-interval=30s \
    --health-timeout=30s \
    --health-retries=3 \
    --name ${DEPLOYMENT_JITSI_JIBRI_CONTAINER_NAME} jitsi/jibri:"${DEPLOYMENT_JITSI_IMAGE_VERSION}"
  echo_info "${DEPLOYMENT_JITSI_JIBRI_CONTAINER_NAME} container started"

  echo_info "Starting Jitsi Web container ${DEPLOYMENT_JITSI_WEB_CONTAINER_NAME} based on image exoplatform/jitsi-web:${DEPLOYMENT_JITSI_IMAGE_VERSION}"
  # Ensure there is no container with the same name
  delete_docker_container ${DEPLOYMENT_JITSI_WEB_CONTAINER_NAME}
  ${DOCKER_CMD} run \
    -d \
    -p "127.0.0.1:${DEPLOYMENT_JITSI_WEB_HTTP_PORT}:80" \
    -p "${DEPLOYMENT_JITSI_WEB_HTTPS_PORT}:443" \
    --env-file ${DEPLOYMENT_DIR}/jitsi.env \
    --network "${DEPLOYMENT_JITSI_NETWORK_NAME}" \
    --network-alias "${DEPLOYMENT_JITSI_NETWORK_NAME}" \
    --restart unless-stopped \
    --health-cmd="wget -qO /dev/null 127.0.0.1 || exit 1" \
    --health-interval=30s \
    --health-timeout=30s \
    --health-retries=3 \
    --name ${DEPLOYMENT_JITSI_WEB_CONTAINER_NAME} exoplatform/jitsi-web:"${DEPLOYMENT_JITSI_IMAGE_VERSION}"
  echo_info "${DEPLOYMENT_JITSI_WEB_CONTAINER_NAME} container started"
  check_jitsi_web_availability
  ${DOCKER_CMD} exec ${DEPLOYMENT_JITSI_WEB_CONTAINER_NAME} bash -c "echo \"interfaceConfig['DEFAULT_LOGO_URL'] = '${DEPLOYMENT_URL}/jitsicall/images/logo.png';\" >> \"/config/interface_config.js\""
  ${DOCKER_CMD} exec ${DEPLOYMENT_JITSI_WEB_CONTAINER_NAME} bash -c "echo \"interfaceConfig['JITSI_WATERMARK_LINK'] = '';\" >> \"/config/interface_config.js\""
  ${DOCKER_CMD} exec ${DEPLOYMENT_JITSI_WEB_CONTAINER_NAME} bash -c "rm -fv /usr/share/jitsi-meet/sounds/recordingOff.mp3 /usr/share/jitsi-meet/sounds/recordingOn.mp3"

  echo_info "Starting Jitsi excalidraw backend container ${DEPLOYMENT_JITSI_EXCALIDRAW_BACKEND_CONTAINER_NAME} based on image exoplatform/exo-excalidraw-backend:${DEPLOYMENT_JITSI_EXCALIDRAW_BACKEND_IMAGE_VERSION}"
  delete_docker_container ${DEPLOYMENT_JITSI_EXCALIDRAW_BACKEND_CONTAINER_NAME}
  ${DOCKER_CMD} run \
    -d \
    --init=true \
    -p "127.0.0.1:${DEPLOYMENT_JITSI_EXCALIDRAW_BACKEND_PORT}:80" \
    --network "${DEPLOYMENT_JITSI_NETWORK_NAME}" \
    --network-alias "${DEPLOYMENT_JITSI_NETWORK_NAME}" \
    --restart unless-stopped \
    -h "jitsi-excalidraw-backend" \
    --health-cmd='wget -qO- http://jitsi-excalidraw-backend &> /dev/null || exit 1' \
    --health-interval=30s \
    --health-timeout=30s \
    --health-retries=3 \
    --name ${DEPLOYMENT_JITSI_EXCALIDRAW_BACKEND_CONTAINER_NAME} jitsi/excalidraw-backend:"${DEPLOYMENT_JITSI_EXCALIDRAW_BACKEND_IMAGE_VERSION}"
  echo_info "${DEPLOYMENT_JITSI_EXCALIDRAW_BACKEND_CONTAINER_NAME} container started"
}

# #############################################################################
# Rootless startup — jitsi stable-11146 and later (uid 1000)
# Differences vs do_start_jitsi_legacy:
#   - Image registry: ghcr.io/jitsi/* instead of Docker Hub jitsi/*
#   - jitsi-web nginx listens on 8000 (http) / 8443 (https) instead of 80/443
#   - jitsi-web /config mounted as tmpfs (rootfs is read-only in rootless mode)
#   - jitsi-web healthcheck targets port 8000
# #############################################################################
do_start_jitsi_rootless() {
  echo_info "Starting Jitsi..."
  if [ "${DEPLOYMENT_JITSI_ENABLED}" == "false" ]; then
    echo_info "Jitsi not enabled, skipping its containers startup"
    return
  fi
  if [[ "$DEPLOYMENT_JITSI_IMAGE_VERSION" =~ ^stable-([0-9]+) ]]; then
    build_number="${BASH_REMATCH[1]}"
    jitsi_major_version=$(( build_number / 1000 ))
  else
    jitsi_major_version="10" # default latest version
  fi
  jibri_recordings_dir="/storage/recordings"
  jibri_logs_dir="/storage/logs"
  # jitsi-web listens on 8443 (not 443) in rootless mode: jibri chrome must be told, it would use https://<domain>
  jibri_base_url="https://${DEPLOYMENT_JITSI_NETWORK_NAME}:8443"
  evaluate_file_content ${ETC_DIR}/jitsi/jitsi.env.j2 ${DEPLOYMENT_DIR}/jitsi.env
  echo_info "Starting Jitsi call container ${DEPLOYMENT_JITSI_CALL_CONTAINER_NAME} based on image ${DEPLOYMENT_JITSI_IMAGE}:${DEPLOYMENT_JITSI_CALL_IMAGE_VERSION:-latest}"
  # Ensure there is no container with the same name
  delete_docker_container ${DEPLOYMENT_JITSI_CALL_CONTAINER_NAME}
  create_docker_network ${DEPLOYMENT_JITSI_NETWORK_NAME}
  ${DOCKER_CMD} pull ${DEPLOYMENT_JITSI_IMAGE}:${DEPLOYMENT_JITSI_CALL_IMAGE_VERSION:-latest}
  ${DOCKER_CMD} run \
    -d \
    -p "127.0.0.1:${DEPLOYMENT_JITSI_CALL_HTTP_PORT}:80" \
    --env-file ${DEPLOYMENT_DIR}/jitsi.env \
    --network "${DEPLOYMENT_JITSI_NETWORK_NAME}" \
    --memory "${DEPLOYMENT_JITSI_MEM_LIMIT}" \
    --name ${DEPLOYMENT_JITSI_CALL_CONTAINER_NAME} ${DEPLOYMENT_JITSI_IMAGE}:${DEPLOYMENT_JITSI_CALL_IMAGE_VERSION:-latest}
  echo_info "${DEPLOYMENT_JITSI_CALL_CONTAINER_NAME} container started"
  check_jitsi_call_availability

  echo_info "Starting Jitsi prosody container ${DEPLOYMENT_JITSI_PROSODY_CONTAINER_NAME} based on image ghcr.io/jitsi/prosody:${DEPLOYMENT_JITSI_IMAGE_VERSION}"
  # Ensure there is no container with the same name
  delete_docker_container ${DEPLOYMENT_JITSI_PROSODY_CONTAINER_NAME}
  # /config on tmpfs: the service accounts (focus, jvb, jibri, recorder) are recreated from the environment
  # at every start. prosodyctl never updates an existing account, so a persistent /config (the image's
  # anonymous volume) keeps stale passwords after a restart (not-authorized login loop).
  ${DOCKER_CMD} run \
    -d \
    --tmpfs /config \
    --tmpfs /prosody-plugins-custom \
    --env-file ${DEPLOYMENT_DIR}/jitsi.env \
    --network "${DEPLOYMENT_JITSI_NETWORK_NAME}" \
    --network-alias "xmpp.${DEPLOYMENT_JITSI_NETWORK_NAME}" \
    --restart unless-stopped \
    -h "jitsi-prosody" \
    --health-cmd="timeout 2 /bin/bash -c '</dev/tcp/jitsi-prosody/5222' && timeout 2 /bin/bash -c '</dev/tcp/jitsi-prosody/5280' || exit 1" \
    --health-interval=30s \
    --health-timeout=30s \
    --health-retries=3 \
    --name ${DEPLOYMENT_JITSI_PROSODY_CONTAINER_NAME} ghcr.io/jitsi/prosody:${DEPLOYMENT_JITSI_IMAGE_VERSION}
  echo_info "${DEPLOYMENT_JITSI_PROSODY_CONTAINER_NAME} container started"

  echo_info "Starting Jitsi Jicofo container ${DEPLOYMENT_JITSI_JICOFO_CONTAINER_NAME} based on image ghcr.io/jitsi/jicofo:${DEPLOYMENT_JITSI_IMAGE_VERSION}"
  # Ensure there is no container with the same name
  delete_docker_container ${DEPLOYMENT_JITSI_JICOFO_CONTAINER_NAME}
  ${DOCKER_CMD} run \
    -d \
    -e JICOFO_MAX_MEMORY="${DEPLOYMENT_JITSI_JICOFO_XMX}" \
    --env-file ${DEPLOYMENT_DIR}/jitsi.env \
    --network "${DEPLOYMENT_JITSI_NETWORK_NAME}" \
    --restart unless-stopped \
    --health-cmd="wget -qO /dev/null http://127.0.0.1:8888/about/health?list_jvb=true || exit 1" \
    --health-interval=30s \
    --health-timeout=30s \
    --health-retries=3 \
    --name ${DEPLOYMENT_JITSI_JICOFO_CONTAINER_NAME} ghcr.io/jitsi/jicofo:"${DEPLOYMENT_JITSI_IMAGE_VERSION}"
  echo_info "${DEPLOYMENT_JITSI_JICOFO_CONTAINER_NAME} container started"

  echo_info "Starting Jitsi JVB container ${DEPLOYMENT_JITSI_JVB_CONTAINER_NAME} based on image ghcr.io/jitsi/jvb:${DEPLOYMENT_JITSI_IMAGE_VERSION}"
  # Ensure there is no container with the same name
  delete_docker_container ${DEPLOYMENT_JITSI_JVB_CONTAINER_NAME}
  ${DOCKER_CMD} run \
    -d \
    -p "${DEPLOYMENT_JITSI_JVB_PORT}:${DEPLOYMENT_JITSI_JVB_PORT}/udp" \
    -p "127.0.0.1:${DEPLOYMENT_JITSI_JVB_COLIBRI_PORT}:9090" \
    -e VIDEOBRIDGE_MAX_MEMORY="${DEPLOYMENT_JITSI_JVB_XMX}" \
    --env-file ${DEPLOYMENT_DIR}/jitsi.env \
    --network "${DEPLOYMENT_JITSI_NETWORK_NAME}" \
    --network-alias "jvb.${DEPLOYMENT_JITSI_NETWORK_NAME}" \
    --restart unless-stopped \
    --health-cmd="curl --silent --fail http://127.0.0.1:8080/about/health || exit 1" \
    --health-interval=30s \
    --health-timeout=30s \
    --health-retries=3 \
    --name ${DEPLOYMENT_JITSI_JVB_CONTAINER_NAME} ghcr.io/jitsi/jvb:"${DEPLOYMENT_JITSI_IMAGE_VERSION}"
  echo_info "${DEPLOYMENT_JITSI_JVB_CONTAINER_NAME} container started"

  echo_info "Starting Jitsi Jibri container ${DEPLOYMENT_JITSI_JIBRI_CONTAINER_NAME} based on image ghcr.io/jitsi/jibri:${DEPLOYMENT_JITSI_IMAGE_VERSION}"
  # Ensure there is no container with the same name
  delete_docker_container ${DEPLOYMENT_JITSI_JIBRI_CONTAINER_NAME}
  cp -v ${ETC_DIR}/jitsi/finalize.sh ${DEPLOYMENT_DIR}/finalize.sh
  chmod +x ${DEPLOYMENT_DIR}/finalize.sh
  # The rootless image regenerates /run/jibri/config/jibri.conf from its env vars on every start and
  # /etc/jitsi/jibri is a symlink to that root-less tmpfs dir: bind-mounting on it makes docker create it as
  # root, so the image can no longer write xorg-video-dummy.conf (Xorg: "no screens found").
  # Our settings go in /config/custom-jibri.conf (copied then included last by the image) and the only
  # writable dir is /storage.
  evaluate_file_content ${ETC_DIR}/jitsi/jibri/jibri.conf.j2 ${DEPLOYMENT_DIR}/jibri.conf
  ${DOCKER_CMD} run \
    -d \
    -v /dev/shm:/dev/shm \
    -v ${DEPLOYMENT_DIR}/jibri.conf:/config/custom-jibri.conf:ro \
    -v ${DEPLOYMENT_DIR}/finalize.sh:/tmp/finalize.sh \
    --env JIBRI_LOGS_DIR=${jibri_logs_dir} \
    --memory "${DEPLOYMENT_JITSI_MEM_LIMIT}" \
    --cap-add SYS_ADMIN \
    --cap-add NET_BIND_SERVICE \
    --device /dev/snd \
    --shm-size=2gb \
    --env-file ${DEPLOYMENT_DIR}/jitsi.env \
    --network "${DEPLOYMENT_JITSI_NETWORK_NAME}" \
    --restart unless-stopped \
    --health-cmd="curl --silent --fail http://127.0.0.1:2222/jibri/api/v1.0/health | jq -e '.status.health.healthStatus == \"HEALTHY\"' || exit 1" \
    --health-interval=30s \
    --health-timeout=30s \
    --health-retries=3 \
    --name ${DEPLOYMENT_JITSI_JIBRI_CONTAINER_NAME} ghcr.io/jitsi/jibri:"${DEPLOYMENT_JITSI_IMAGE_VERSION}"
  echo_info "${DEPLOYMENT_JITSI_JIBRI_CONTAINER_NAME} container started"

  echo_info "Starting Jitsi Web container ${DEPLOYMENT_JITSI_WEB_CONTAINER_NAME} based on image exoplatform/jitsi-web:${DEPLOYMENT_JITSI_IMAGE_VERSION}"
  # Ensure there is no container with the same name
  delete_docker_container ${DEPLOYMENT_JITSI_WEB_CONTAINER_NAME}
  # The image copies /config to /run/web/config and appends these two files to the generated
  # config.js / interface_config.js (a docker exec appending to /config/interface_config.js has no effect)
  evaluate_file_content ${ETC_DIR}/jitsi/web/custom-config.js.j2 ${DEPLOYMENT_DIR}/jitsi-web-custom-config.js
  cp -v ${ETC_DIR}/jitsi/web/custom-interface_config.js ${DEPLOYMENT_DIR}/jitsi-web-custom-interface_config.js
  ${DOCKER_CMD} run \
    -d \
    --mount type=tmpfs,destination=/config \
    -v ${DEPLOYMENT_DIR}/jitsi-web-custom-config.js:/config/custom-config.js:ro \
    -v ${DEPLOYMENT_DIR}/jitsi-web-custom-interface_config.js:/config/custom-interface_config.js:ro \
    -p "127.0.0.1:${DEPLOYMENT_JITSI_WEB_HTTP_PORT}:8000" \
    -p "${DEPLOYMENT_JITSI_WEB_HTTPS_PORT}:8443" \
    --env-file ${DEPLOYMENT_DIR}/jitsi.env \
    --network "${DEPLOYMENT_JITSI_NETWORK_NAME}" \
    --network-alias "${DEPLOYMENT_JITSI_NETWORK_NAME}" \
    --restart unless-stopped \
    --health-cmd="wget -qO /dev/null 127.0.0.1:8000 || exit 1" \
    --health-interval=30s \
    --health-timeout=30s \
    --health-retries=3 \
    --name ${DEPLOYMENT_JITSI_WEB_CONTAINER_NAME} exoplatform/jitsi-web:"${DEPLOYMENT_JITSI_IMAGE_VERSION}"
  echo_info "${DEPLOYMENT_JITSI_WEB_CONTAINER_NAME} container started"
  check_jitsi_web_availability

  echo_info "Starting Jitsi excalidraw backend container ${DEPLOYMENT_JITSI_EXCALIDRAW_BACKEND_CONTAINER_NAME} based on image exoplatform/exo-excalidraw-backend:${DEPLOYMENT_JITSI_EXCALIDRAW_BACKEND_IMAGE_VERSION}"
  delete_docker_container ${DEPLOYMENT_JITSI_EXCALIDRAW_BACKEND_CONTAINER_NAME}
  ${DOCKER_CMD} run \
    -d \
    --init=true \
    -p "127.0.0.1:${DEPLOYMENT_JITSI_EXCALIDRAW_BACKEND_PORT}:80" \
    --network "${DEPLOYMENT_JITSI_NETWORK_NAME}" \
    --network-alias "${DEPLOYMENT_JITSI_NETWORK_NAME}" \
    --restart unless-stopped \
    -h "jitsi-excalidraw-backend" \
    --health-cmd='wget -qO- http://jitsi-excalidraw-backend &> /dev/null || exit 1' \
    --health-interval=30s \
    --health-timeout=30s \
    --health-retries=3 \
    --name ${DEPLOYMENT_JITSI_EXCALIDRAW_BACKEND_CONTAINER_NAME} jitsi/excalidraw-backend:"${DEPLOYMENT_JITSI_EXCALIDRAW_BACKEND_IMAGE_VERSION}"
  echo_info "${DEPLOYMENT_JITSI_EXCALIDRAW_BACKEND_CONTAINER_NAME} container started"
}

do_start_jitsi() {
  echo_info "Starting Jitsi..."
  if [ "${DEPLOYMENT_JITSI_ENABLED}" == "false" ]; then
    echo_info "Jitsi not enabled, skipping its containers startup"
    return
  fi
  # The startup mode follows the Jitsi image, not the PLF version: rootless images (uid 1000,
  # ghcr.io/jitsi/*) start with stable-11146. Non stable-NNNN tags (latest, unstable) are rootless.
  local rootless_min_build=11146
  if [[ "${DEPLOYMENT_JITSI_IMAGE_VERSION}" =~ ^stable-([0-9]+) ]] && (( BASH_REMATCH[1] < rootless_min_build )); then
    echo_info "Jitsi image ${DEPLOYMENT_JITSI_IMAGE_VERSION} < stable-${rootless_min_build}: using legacy Jitsi startup"
    do_start_jitsi_legacy
  else
    echo_info "Jitsi image ${DEPLOYMENT_JITSI_IMAGE_VERSION} >= stable-${rootless_min_build}: using rootless Jitsi startup"
    do_start_jitsi_rootless
  fi
}

check_jitsi_call_availability() {
  echo_info "Waiting for Jitsi Call availability on port ${DEPLOYMENT_JITSI_CALL_HTTP_PORT}"
  local count=0
  local try=600
  local wait_time=1
  local RET=-1

  while [ $count -lt $try -a $RET -ne 0 ]; do
    count=$(( $count + 1 ))
    set +e
    curl -s -q --max-time ${wait_time} http://localhost:${DEPLOYMENT_JITSI_CALL_HTTP_PORT}  > /dev/null
    RET=$?
    if [ $RET -ne 0 ]; then
      [ $(( ${count} % 10 )) -eq 0 ] && echo_info "Jitsi Call not yet available (${count} / ${try})..."
      echo_dot
      sleep $wait_time
    fi
    set -e
  done
  if [ $count -eq $try ]; then
    echo_error "Jitsi Call ${DEPLOYMENT_JITSI_CALL_CONTAINER_NAME} not available after $(( ${count} * ${wait_time}))s"
    exit 1
  fi
  echo_info "Jitsi Call ${DEPLOYMENT_JITSI_CALL_CONTAINER_NAME} up and available"
}

check_jitsi_web_availability() {
  echo_info "Waiting for Jitsi Web availability on port ${DEPLOYMENT_JITSI_WEB_HTTPS_PORT}"
  local count=0
  local try=600
  local wait_time=1
  local RET=-1

  while [ $count -lt $try -a $RET -ne 0 ]; do
    count=$(( $count + 1 ))
    set +e
    curl -s -q --max-time ${wait_time} http://localhost:${DEPLOYMENT_JITSI_WEB_HTTP_PORT}  > /dev/null
    RET=$?
    if [ $RET -ne 0 ]; then
      [ $(( ${count} % 10 )) -eq 0 ] && echo_info "Jitsi Web not yet available (${count} / ${try})..."
      echo_dot
      sleep $wait_time
    fi
    set -e
  done
  if [ $count -eq $try ]; then
    echo_error "Jitsi Web ${DEPLOYMENT_JITSI_WEB_CONTAINER_NAME} not available after $(( ${count} * ${wait_time}))s"
    exit 1
  fi
  echo_info "Jitsi Web ${DEPLOYMENT_JITSI_WEB_CONTAINER_NAME} up and available"
}

# #############################################################################
# Env var to not load it several times
_FUNCTIONS_JITSI_LOADED=true
echo_debug "_function_jitsi.sh Loaded"