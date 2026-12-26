#!/bin/bash -eu

# if the script was started from the base directory, then the
# expansion returns a period
if test "${SCRIPT_DIR}" == "."; then
  SCRIPT_DIR="$PWD"
# if the script was not called with an absolute path, then we need to add the
# current working directory to the relative path of the script
elif test "${SCRIPT_DIR:0:1}" != "/"; then
  SCRIPT_DIR="$PWD/${SCRIPT_DIR}"
fi

# Load shared functions (they are specific to ADT)
source "${SCRIPT_DIR}/_functions_core.sh"
source "${SCRIPT_DIR}/_functions_aliases.sh"
source "${SCRIPT_DIR}/_functions_string.sh"
source "${SCRIPT_DIR}/_functions_system.sh"
source "${SCRIPT_DIR}/_functions_files.sh"
source "${SCRIPT_DIR}/_functions_download.sh"
source "${SCRIPT_DIR}/_functions_git.sh"
source "${SCRIPT_DIR}/_functions_ufw.sh"
source "${SCRIPT_DIR}/_functions_apache.sh"
source "${SCRIPT_DIR}/_functions_web.sh"
source "${SCRIPT_DIR}/_functions_logrotate.sh"
source "${SCRIPT_DIR}/_functions_awstats.sh"
source "${SCRIPT_DIR}/_functions_plf.sh"
source "${SCRIPT_DIR}/_functions_tomcat.sh"
source "${SCRIPT_DIR}/_functions_jbosseap.sh"
source "${SCRIPT_DIR}/_functions_docker.sh"
source "${SCRIPT_DIR}/_functions_database.sh"
source "${SCRIPT_DIR}/_functions_es.sh"
source "${SCRIPT_DIR}/_functions_chat.sh"
source "${SCRIPT_DIR}/_functions_onlyoffice.sh"
source "${SCRIPT_DIR}/_functions_ldap.sh"
source "${SCRIPT_DIR}/_functions_iframely.sh"
source "${SCRIPT_DIR}/_functions_mailpit.sh"
source "${SCRIPT_DIR}/_functions_matrix.sh"
source "${SCRIPT_DIR}/_functions_clamav.sh"
source "${SCRIPT_DIR}/_functions_ai.sh"
source "${SCRIPT_DIR}/_functions_frontail.sh"
source "${SCRIPT_DIR}/_functions_debugproxy.sh"
source "${SCRIPT_DIR}/_functions_keycloak.sh"
source "${SCRIPT_DIR}/_functions_cloudbeaver.sh"
source "${SCRIPT_DIR}/_functions_lam.sh"
source "${SCRIPT_DIR}/_functions_jitsi.sh"
source "${SCRIPT_DIR}/_functions_cmis.sh"
source "${SCRIPT_DIR}/_functions_certbot.sh"
source "${SCRIPT_DIR}/_functions_caldav.sh"

# #################################################################################
#
# All following functions are usable only in ADT context using shared env variables
#
# #################################################################################

#
# Usage message
#
print_usage() {
  cat << EOF

  usage: $0 <action>

This script manages automated deployment of eXo products for testing purpose.

Action
------
  deploy           Deploys (Download+Configure) the server
  download-dataset Downloads the dataset required by the server
  start            Starts the server
  stop             Stops the server
  restart          Restarts the server
  undeploy         Undeploys (deletes) the server

  start-all        Starts all deployed servers
  stop-all         Stops all deployed servers
  restart-all      Restarts all deployed servers
  undeploy-all     Undeploys (deletes) all deployed servers
  list             Lists all deployed servers

  init             Initializes the environment
  update-repos     Update Git repositories used by the web front-end
  build-web        Builds the adt-web front-end binary (web/, Go) into ADT_WEB_BIN (nothing to do when the sources did not change)
  deploy-web       Builds adt-web, writes its environment file from the ADT variables and restarts its service when something changed ("init" does it too)
  web-server       Builds and starts adt-web in the foreground to test the front-end, without Apache. It automatically activates the development mode.

Environment Variables
---------------------

  They may be configured in the current shell environment or /etc/default/adt or \$HOME/.adtrc

  Global Settings
  ===============

  ADT_DATA                          : The path where data have to be stored (default: under the script path - ${SCRIPT_DIR})

  ACCEPTANCE_SCHEME                 : The scheme to use to deploy the acceptance server (default: 'http' if ADT_DEV_MODE=true, 'https' otherwise; values : http | https)
  ACCEPTANCE_HOST                   : The hostname (vhost) where is deployed the acceptance server (default: 'localhost' if ADT_DEV_MODE=true, 'acceptance.exoplatform.org' otherwise)
  ACCEPTANCE_PORT                   : The server port on which the acceptance front-end is listening (default: '8080' if ADT_DEV_MODE=true, '80' otherwise)
  ACCEPTANCE_SERVERS                : A comma separated list of all acceptance front-end URLs to aggregate (default: 'http://localhost:8080' if ADT_DEV_MODE=true, 'https://acceptance.exoplatform.org' otherwise)
  CROWD_ACCEPTANCE_APP_NAME         : The crowd application used to authenticate the front-end (default: none)
  CROWD_ACCEPTANCE_APP_PASSWORD     : The crowd application's password used to authenticate the front-end (default: none)
  LDAP_ACCEPTANCE_BIND_DN           : The LDAP Bind DN used to authenticate the front-end (default: none)
  LDAP_ACCEPTANCE_BIND_PASSWORD     : The LDAP Bind DN's password used to authenticate the front-end (default: none)
  LDAP_ACCEPTANCE_APACHE2_ADMIN_DN     : The full DN of the LDAP group allowed to open the front-end debug pages (default: cn=exo-team-swf,ou=groups,dc=exoplatform,dc=org)
  CLOUDBEAVER_LDAP_ADMIN_GROUP      : The full DN of the LDAP group whose members administrate Cloudbeaver (default: none)
  ADT_SESSION_PASSPHRASE            : Secret used to encrypt the front-end login session cookie (default: none, required)
  ADT_WEB_BIN                       : Where "init" and "build-web" install the adt-web binary (default: \${ADT_DATA}/bin/adt-web)
  ADT_WEB_SOCKET                    : The unix socket adt-web listens on and Apache proxies to (default: /run/adt-web/adt-web.sock)
  ADT_WEB_SOCKET_GROUP              : The group given to that socket so Apache (www-data) can connect (default: www-data)
  ADT_WEB_SERVICE                   : The systemd service "init" restarts when adt-web or its environment changed (default: adt-web)
  ADT_WEB_ENV_FILE                  : The environment file "init" writes for that service (default: \${ADT_DATA}/conf/adt-web.env)
  ADT_WEB_CSP                       : The Content-Security-Policy of the adt-web pages: enforce, report-only (the browser only logs what it would block) or off (default: enforce)
  ADT_ADMIN_USERS                   : Comma-separated logins of the dashboard administrators, who can change the base branch of a feature branch (default: none)
  ADT_WEB_GO_IMAGE                  : The image used to build adt-web when no suitable Go is installed (default: a pinned golang:<go version>-alpine image, by digest)
  APACHE_SSL_CERTIFICATE_FILE       : Apache SSLCertificateFile for HTTPS setup (PEM bundle including certificate chain)
  APACHE_SSL_CERTIFICATE_KEY_FILE   : Apache SSLCertificateKeyFile for HTTPS setup

  REPOSITORY_SERVER_BASE_URL        : The Maven repository URL used to download artifacts (default: https://repository.exoplatform.org)
  REPOSITORY_USERNAME               : The username to logon on \$REPOSITORY_SERVER_BASE_URL if necessary (default: none)
  REPOSITORY_PASSWORD               : The password to logon on \$REPOSITORY_SERVER_BASE_URL if necessary (default: none)

  ADT_DEBUG                         : Display debug details (default: false; values : true | false)
  ADT_DEV_MODE                      : Development mode. Apache server, awstats and ufw are deactivated. (default: false; values : true | false)
  ADT_OFFLINE                       : Use only local resources, don''t do any remote operations. (default: false; values : true | false)

  Instance Settings
  =================

  PRODUCT_NAME                      : The product you want to manage. Possible values are :
    gatein         GateIn Community edition                - Apache Tomcat bundle
    exogtn         GateIn eXo edition                      - Apache Tomcat bundle
    plf            eXo Platform Standard Edition           - Apache Tomcat bundle
    plfcom         eXo Platform Community Edition          - Apache Tomcat bundle
    meeds          Meeds.io                                - Apache Tomcat bundle
    plfent         eXo Platform Express/Enterprise Edition - Apache Tomcat bundle
    plfenteap      eXo Platform Express/Enterprise Edition - JBoss EAP bundle
    plftrial       eXo Platform Trial Edition              - Apache Tomcat bundle
    plfdemo        eXo Platform Demo Edition               - Apache Tomcat bundle
    addonchat      eXo Platform + eXo Addon Chat           - Apache Tomcat bundle
    compint        eXo Company Intranet                    - Apache Tomcat bundle
    community      eXo Community Website                   - Apache Tomcat bundle
    docs           eXo Platform Documentations Website     - Apache Tomcat bundle

  PRODUCT_VERSION                   : The version of the product. Can be either a release (X.Y.Z), a snapshot (X.Y.Z-SNAPSHOT), or a continuous deployment using -MLT (latest) / -MBL (before latest) / -GA (latest GA release only, no milestone/RC/CP/build suffix) with optional Z wildcard for the minor version (e.g. 7.2.0-MLT, 7.2.Z-MLT, 7.2.Z-meed-MLT or 7.2.Z-GA)
  INSTANCE_ID                       : The id of the instance. Use this property to deploy several time the same PRODUCT_NAME and PRODUCT_VERSION couple (default: none)

  DEPLOYMENT_HEALTHCHECK_TIMEOUT    : Seconds to wait for /healthcheck to answer 200 after a Tomcat startup, 8.0+ (default: 120)
  DEPLOYMENT_LABELS                 : Comma separated labels for a deployment \" (default: none)

  DEPLOYMENT_SKIP_ACCOUNT_SETUP     : Do you want to skip the account creation form and use default accounts (default: false; values : true | false)
  DEPLOYMENT_ROOT_PASSWORD_RANDOM   : (8.0+ only) Does the first start give the root account a random password instead of showing the account creation form. The password is written once, owner-only, to <data dir>/bootstrap/root-password of the instance, and root must change it at the first sign-in (default: true for a new 8.0+ instance, false when data are kept or restored (DEPLOYMENT_MODE) and before 8.0; values : true | false). Ignored when DEPLOYMENT_SKIP_ACCOUNT_SETUP or DEPLOYMENT_DEV_ENABLED is true
  DEPLOYMENT_ROOT_PASSWORD_FILE     : (8.0+ only) Absolute path of a file (readable by the deploy user, 1 KB at most) holding the password to give the root account at the first start, instead of showing the account creation form. It takes priority over DEPLOYMENT_ROOT_PASSWORD_RANDOM, root is not forced to change it, and only the path (never the password) goes to the server options (default: none). Ignored when DEPLOYMENT_SKIP_ACCOUNT_SETUP or DEPLOYMENT_DEV_ENABLED is true
  DEPLOYMENT_SKIP_REGISTER          : Do you want to skip the register step (default: false; values : true | false)

  DEPLOYMENT_APACHE_SECURITY        : Do you want to have a public or a private deployment (default: private; values : private | public)
  DEPLOYMENT_APACHE_VHOST_ALIAS     : Do you want to add an Apache ServerAlias directive to access the deployed instance through a more userfriendly url (ex: try.exoplatform.com for a public demo)
  DEPLOYMENT_APACHE_HTTPS_ENABLED   : Do you want to add an HTTPs VirtualHost (default: false; values : true | false)
  DEPLOYMENT_APACHE_HTTPSONLY_ENABLED : Do you want to use a HTTPs VirtualHost (default: false; values : true | false)
  DEPLOYMENT_PORT_PREFIX            : Default prefix for all ports (2 digits will be added after it for each required port)

  DEPLOYMENT_JVM_SIZE_MAX           : Maximum heap memory size (default: 2g)
  DEPLOYMENT_JVM_SIZE_MIN           : Minimum heap memory size (default: 512m)
  DEPLOYMENT_JVM_PERMSIZE_MAX       : Maximum permgem memory size (default: 256m)
  DEPLOYMENT_OPTS                   : Additional JVM parameters to pass to the startup. Take care to escape characters like \" (default: none)

  DEPLOYMENT_DOCKER_HOST            : The docker host to use to deploy containers (default: unix://)
  DEPLOYMENT_DOCKER_CMD             : The docker command to execute (default: docker)

  DEPLOYMENT_DB_TYPE          : Which database do you want to use for your deployment ? (default: HSQLDB; values : HSQLDB | MYSQL | DOCKER_MYSQL | DOCKER_POSTGRES | DOCKER_MARIADB | DOCKER_ORACLE | DOCKER_SQLSERVER)
  DEPLOYMENT_DATABASE_VERSION       : Which database version do you want to use for your deployment ? (no default)

  DEPLOYMENT_MODE                   : How data are processed during a restart or deployment (default: KEEP_DATA for restart, NO_DATA for deploy; values : NO_DATA - All existing data are removed | KEEP_DATA - Existing data are kept | RESTORE_DATASET | DUMP_DATASET - The latest dataset - if exists -  is restored)

  DEPLOYMENT_LDAP_URL               : LDAP URL to use if the server is using one (default: none)
  DEPLOYMENT_LDAP_ADMIN_DN          : LDAP DN to use to logon into the LDAP server
  DEPLOYMENT_LDAP_ADMIN_PWD         : LDAP password to use to logon into the LDAP server

  DEPLOYMENT_OAUTH_FACEBOOK_CLIENT_ID     : Identifier for Facebook OAuth integration (used by community)
  DEPLOYMENT_OAUTH_FACEBOOK_CLIENT_SECRET : Secret for Facebook OAuth integration (used by community)
  DEPLOYMENT_OAUTH_GOOGLE_CLIENT_ID       : Identifier for Google OAuth integration (used by community)
  DEPLOYMENT_OAUTH_GOOGLE_CLIENT_SECRET   : Secret for Facebook OAuth integration (used by community)
  DEPLOYMENT_OAUTH_LINKEDIN_CLIENT_ID     : Identifier for LinkedIn OAuth integration (used by community)
  DEPLOYMENT_OAUTH_LINKEDIN_CLIENT_SECRET : Secret for Facebook OAuth integration (used by community)

  DEPLOYMENT_EXTENSIONS             : Comma separated list of PLF extensions to install. "all" to install all extensions available. Empty string for none. (default: all)

  DEPLOYMENT_ES_ENABLED             : Do we need to configure elasticsearch (default: true; values : true|false)
  DEPLOYMENT_ES_EMBEDDED            : Do we use an embedded Elasticsearch deployment or not (default: true; values: true|false)
  DEPLOYMENT_ES_IMAGE               : Which docker image to use for standalone elasticsearch (default: exoplatform/elasticsearch)
  DEPLOYMENT_ES_IMAGE_VERSION       : Which version of the ES image to use (default 0.5.0 for PLF 4.4, 1.1.1 for plf 5.0, 1.2.0 for PLF 5.1)
  DEPLOYMENT_ES_HEAP                : Size of Elasticsearch heap (default: 512m)

  DEPLOYMENT_CHAT_ENABLE            : Do we need to initiallize chat environment
  DEPLOYMENT_CHAT_EMBEDDED          : Do we use the embedded Chat Server or not (default: true; values: true|false)
  DEPLOYMENT_CHAT_SERVER_IMAGE      : Which chat server image to use (default: exoplatform/chat-server)"
  DEPLOYMENT_CHAT_SERVER_VERSION    : Which version of chat server to use with the chat server
  DEPLOYMENT_CHAT_MONGODB_TYPE      : Type of mongodb deployment (default: DOCKER if chat embedded is true, HOST otherwise, values: HOST|DOCKER) 
  DEPLOYMENT_CHAT_MONGODB_IMAGE     : Which mongodb image to use (default: mongo)"
  DEPLOYMENT_CHAT_MONGODB_VERSION   : Which version of mongodb to use with the chat server (default: 3.2)
  DEPLOYMENT_CHAT_INTERMEDIATE_MONGODB_UPGRADE_VERSIONS   : Which versions of mongodb to use with the chat server during mongo upgrade

  DEPLOYMENT_CMISSERVER_ENABLED     : Enable the deployment of a dedicated CMIS server, as exo-cloud-drive is not only about CMIS, it can be deloyed without a CMIS server when this param isn't set to true. (default: false; values: true|false)
  DEPLOYMENT_CMIS_IMAGE             : Which docker image to use for the cmis server (default: exoplatform/cmis-server)
  DEPLOYMENT_CMIS_IMAGE_VERSION     : Which version of the cmis server image to use (default: 1.0)
  DEPLOYMENT_CMIS_USERS_PASSWORD    : Which password to use for the cmis users (by default, use the cmis image default)

  DEPLOYMENT_ES_EMBEDDED_MIGRATION_ENABLED  : Enable elastic serach migration from embedded to standalone
  DEPLOYMENT_ES_MIGRATION_ENABLED  : Enable elasticserach migration
  DEPLOYMENT_ES_INTERMEDIATE_UPGRADE_VERSIONS  : elasticseach intermediate versions used in migration
  DEPLOYMENT_GZIP_ENABLED           : Enable Gzip Compression on the Tomcat Server
  DEPLOYMENT_LOGBACK_LOGGERS        : Enable Debug logging for java packages (comma seperated eg: org.exoplatform:DEBUG,org.hibernate,org.springframework:ERROR), Default logging level is DEBUG
  DEPLOYMENT_UPLOAD_MAX_FILE_SIZE   : Configure the max size for file upload in eXo (in MB)
  DEPLOYMENT_STAGING_ENABLED        : Enable Staging nexus repositories deployment 
  DEPLOYMENT_DEBUG_ENABLED          : Enable the JVM remote debug (JDWP). Reachable through the authenticated vhost URI /debug-ws (default: false)
  DEPLOYMENT_DEBUG_EXPOSE_PORT      : Legacy : expose the JDWP port on all interfaces, WITHOUT authentication (default: false)

  DEPLOYMENT_CERTBOT_ENABLED                : Enable Certbot integration for automatic SSL certificate issuance and renewal
  DEPLOYMENT_CERTBOT_CERT_EXPIRE_PERIOD     : Certificate renewal threshold in seconds (e.g., 2592000 = 30 days before expiry)
  DEPLOYMENT_CERTBOT_ACME_SERVER            : ACME server URL used for certificate issuance (e.g., Let's Encrypt endpoint)
  DEPLOYMENT_CERTBOT_EAB_KID                : External Account Binding Key ID for ACME registration (leave empty if not required)
  DEPLOYMENT_CERTBOT_EAB_HMAC_KEY           : External Account Binding HMAC key for ACME (leave empty if not required)
  DEPLOYMENT_CERTBOT_FORCE_RENEWAL          : Force renewal of certificate even if not close to expiry
  DEPLOYMENT_CERTBOT_UNDEPLOY_CERT_REMOVAL  : Remove certificates from the system upon undeploy

  DEPLOYMENT_CERTBOT_CONFIG_FOLDER          : Filesystem path where Certbot stores certificates and configurations
  DEPLOYMENT_CERTBOT_WEBROOT_PATH           : Webroot path used by Certbot for HTTP-01 challenge validation


EOF
}

# find_instance_file <VAR> <DIR> <BASENAME> <PRODUCT_NAME>
# Finds which file to use and store its path in <VAR>
# We'll try to find it in the directory <DIR> and we'll select it in this order :
# <PRODUCT_NAME>-${PRODUCT_VERSION}-<BASENAME>
# <PRODUCT_NAME>-${PRODUCT_BRANCH}-<BASENAME>
# <PRODUCT_NAME>-${PRODUCT_MAJOR_BRANCH}-<BASENAME>
# <PRODUCT_NAME>-<BASENAME>
# <BASENAME>.patch
find_instance_file() {
  local _variable=$1
  local _patchDir=$2
  local _basename=$3
  local _product=$4
  find_file ${_variable}  \
 "$_patchDir/$_basename"  \
 "$_patchDir/$_product-$_basename"  \
 "$_patchDir/$_product-${PRODUCT_MAJOR_BRANCH}-$_basename"  \
 "$_patchDir/$_product-${PRODUCT_BRANCH}-$_basename"  \
 "$_patchDir/$_product-${PRODUCT_VERSION}-$_basename"
}

# Boolean parameters are run as commands ('if ${DEPLOYMENT_CHAT_ENABLED}'): anything but true/false would be executed
validate_ci_booleans() {
  local _name
  for _name in $(compgen -v); do
    case "${_name}" in
      DEPLOYMENT_*_ENABLED|DEPLOYMENT_CHAT_EMBEDDED|DEPLOYMENT_ES_EMBEDDED|DEPLOYMENT_DEBUG_EXPOSE_PORT|DEPLOYMENT_FORCE_JDBC_DRIVER_ADDON|DEPLOYMENT_KEYCLOAK_SAML_LOGIN_PAGE|DEPLOYMENT_KEYCLOAK_SAML_SESSION_VALVE|DEPLOYMENT_SAML_LOGIN_PAGE_SUPPORTED|DEPLOYMENT_SAML_SP_NAMING|DEPLOYMENT_SKIP_REGISTER|DEPLOYMENT_SKIP_ACCOUNT_SETUP)
        validate_value "${_name}" '^(true|false)$' "true or false only"
        ;;
    esac
  done
}

#
# The platform bootstraps the root password from 8.0: older versions would ignore the options, so they are dropped with a warning
#
supports_root_password_bootstrap() {
  [[ "${PRODUCT_VERSION}" =~ ^([89]|[1-9][0-9]+)\. ]]
}

# NO_DATA, or an instance that was never deployed and so has nothing to keep
starts_from_empty_data() {
  case "${DEPLOYMENT_MODE:-NO_DATA}" in
    NO_DATA) return 0 ;;
    RESTORE_DATASET) return 1 ;;
  esac
  [ ! -e "${ADT_CONF_DIR}/${INSTANCE_KEY}.${ACCEPTANCE_HOST}" ]
}

restrict_root_password_options() {
  supports_root_password_bootstrap && return 0
  if [ "${DEPLOYMENT_ROOT_PASSWORD_RANDOM}" = "true" ] || [ -n "${DEPLOYMENT_ROOT_PASSWORD_FILE}" ]; then
    echo_warn "DEPLOYMENT_ROOT_PASSWORD_RANDOM and DEPLOYMENT_ROOT_PASSWORD_FILE need 8.0 or later: ignored for ${PRODUCT_VERSION}"
  fi
  env_var "DEPLOYMENT_ROOT_PASSWORD_RANDOM" false
  env_var "DEPLOYMENT_ROOT_PASSWORD_FILE" ""
}

#
# Only deploy renders the file's path: the other actions (stop, undeploy...) must not depend on it. The server reads 1 KB at most
# and, on a file it refuses, leaves the account creation form open.
#
check_root_password_file() {
  local _file="${DEPLOYMENT_ROOT_PASSWORD_FILE:-}"
  [ "${ACTION}" = "deploy" ] && [ -n "${_file}" ] || return 0
  # not read by the server
  [ "${DEPLOYMENT_SKIP_ACCOUNT_SETUP:-false}" = "true" ] || [ "${DEPLOYMENT_DEV_ENABLED:-false}" = "true" ] && return 0
  if [ ! -f "${_file}" ] || [ ! -r "${_file}" ] || [ "$(wc -c < "${_file}")" -gt 1024 ] || ! grep -q '[^[:space:]]' "${_file}"; then
    echo_error "DEPLOYMENT_ROOT_PASSWORD_FILE ${_file} must be a readable file holding a password, 1 KB at most"
    exit 1
  fi
}

#
# Decode command line parameters
#
initialize_product_settings() {
  validate_env_var "ACTION"

  # What a deployment starts from comes from CI parameters and developers: checked before anything uses it
  validate_value PRODUCT_NAME    '^[A-Za-z][A-Za-z0-9_-]{0,40}$'            "letters, digits, '-' and '_' only (41 at most), starting with a letter"
  validate_value PRODUCT_VERSION '^[A-Za-z0-9][A-Za-z0-9._+-]{0,80}$'       "letters, digits, '.', '_', '+' and '-' only (81 at most)"
  validate_value INSTANCE_ID     '^[A-Za-z0-9][A-Za-z0-9._-]{0,40}$'        "letters, digits, '.', '_' and '-' only (41 at most)"
  validate_value DEPLOYMENT_PORT_PREFIX '^[0-9]{1,3}$' "one to three digits"
  validate_value DS_FILENAME      '^[A-Za-z0-9][A-Za-z0-9._+-]*$' "a file name prefix (letters, digits, '.', '_', '+' and '-')"
  validate_value DS_TARGET_SERVER '^([A-Za-z0-9_][A-Za-z0-9._-]*@)?[A-Za-z0-9][A-Za-z0-9.-]*$' "[user@]host"
  validate_ci_booleans

  # Docker properties
  configurable_env_var "DEPLOYMENT_DOCKER_HOST"     "unix://"
  configurable_env_var "DEPLOYMENT_DOCKER_CMD"      "docker"
  configurable_env_var "DOCKER_CMD"                 "${DEPLOYMENT_DOCKER_CMD} -H ${DEPLOYMENT_DOCKER_HOST}"

  # ${PRODUCT_BRANCH} is computed from ${PRODUCT_VERSION} and is equal to the version up to the latest dot
  # and with x added. ex : 3.5.0-M4-SNAPSHOT => 3.5.x, 1.1.6-SNAPSHOT => 1.1.x
  env_var PRODUCT_BRANCH `expr "${PRODUCT_VERSION}" : '\([0-9]*\.[0-9]*\).*'`".x"
  env_var PRODUCT_MAJOR_BRANCH `expr "${PRODUCT_VERSION}" : '\([0-9]*\).*'`".x"
  configurable_env_var "INSTANCE_ID" ""
  configurable_env_var "INSTANCE_TOKEN" ""


  if [ ! -z "${INSTANCE_TOKEN:-}" ]; then
    if [[ ! "${INSTANCE_TOKEN}" =~ ^\{?[A-F0-9a-f]{8}-[A-F0-9a-f]{4}-[A-F0-9a-f]{4}-[A-F0-9a-f]{4}-[A-F0-9a-f]{12}\}?$ ]]; then 
      echo_error "${INSTANCE_TOKEN} must be a valid UUID Token!"
      exit 1
    fi
    env_var "INSTANCE_KEY" "${PRODUCT_NAME}-${INSTANCE_TOKEN:0:8}"
  elif [ -z "${INSTANCE_ID}" ]; then
    env_var "INSTANCE_KEY" "${PRODUCT_NAME}-${PRODUCT_VERSION}"
  else
    env_var "INSTANCE_KEY" "${PRODUCT_NAME}-${PRODUCT_VERSION}-${INSTANCE_ID}"
  fi

  # validate additional parameters
  case "${ACTION}" in
    start | stop | restart | undeploy | deploy | download-dataset)
    # Mandatory env vars. They need to be defined before launching the script
      validate_env_var "PRODUCT_NAME"
      validate_env_var "PRODUCT_VERSION"
      configurable_env_var "INSTANCE_ID" ""

      # Defaults values we can override by product/branch/version
      configurable_env_var "EXO_PROFILES" "all"
      # Comma separated list of PLF extensions to install. all (by default) to install all extensions available. Empty string for none.
      configurable_env_var "DEPLOYMENT_EXTENSIONS" "all"
      # Comma separated list of PLF add-ons to install using the add-ons manager. Empty string for none. (default: none)
      configurable_env_var "DEPLOYMENT_ADDONS" ""
      configurable_env_var "DEPLOYMENT_ADDONS_CATALOG" ""
      configurable_env_var "DEPLOYMENT_ADDONS_MANAGER_CONFLICT_MODE" "" # used for add-on manager --conflict parameter (default: none) (possible values: fail / skip / overwrite)
      configurable_env_var "DEPLOYMENT_ADDONS_MANAGER_NOCOMPAT_MODE" "" # used for add-on manager --no-compat parameter (default: none) (possible values: true / false)
      configurable_env_var "DEPLOYMENT_ADDONS_MANAGER_UNSTABLE_MODE" "" # used for add-on manager --unstable parameter (default: none) (possible values: true / false)
      configurable_env_var "DEPLOYMENT_ADDONS_MANAGER_PATCHES_NOCOMPAT_MODE" "" # used for add-on manager --no-compat parameter when installing patches (default: none) (possible values: true / false)
      # Comma separated list of patches to install using addon-ons manager. Empty string for none. (default: none)
      configurable_env_var "DEPLOYMENT_PATCHES" ""
      # http on purpose: https://patches.exoplatform.org asks for basic auth
      configurable_env_var "DEPLOYMENT_PATCHES_CATALOG" "http://patches.exoplatform.org/catalog.json"
      configurable_env_var "DEPLOYMENT_ADDONS_MANAGER_PATCHES_CONFLICT_MODE" "overwrite" # used for add-on manager --conflict parameter (default: overwrite) (possible values: fail / skip / overwrite)
      # Comma separated list of addons to remove using addon-ons manager. Empty string for none. (default: none)
      configurable_env_var "DEPLOYMENT_ADDONS_TOREMOVE" ""
      # Additional command line settings to pass to the startup
      configurable_env_var "DEPLOYMENT_OPTS" ""
      configurable_env_var "DEPLOYMENT_APPSRV_VERSION" "7.0.75" #Default version used to download additional resources like JMX lib
      env_var "DEPLOYMENT_DATABASE_ENABLED" true
      env_var "DEPLOYMENT_DATABASE_NAME" ""
      env_var "DEPLOYMENT_DATABASE_USER" ""
      configurable_env_var "DEPLOYMENT_DB_IDM_DEFAULT_NAME" "idm"
      configurable_env_var "DEPLOYMENT_DB_JCR_DEFAULT_NAME" "jcr"
      configurable_env_var "DEPLOYMENT_DB_JPA_DEFAULT_NAME" "jpa"
      env_var "DEPLOYMENT_GATEIN_CONF_PATH" "gatein/conf/configuration.properties"
      env_var "DEPLOYMENT_SERVER_SCRIPT" "bin/gatein.sh"
      env_var "DEPLOYMENT_SERVER_LOG_FILE" "catalina.out"
      env_var "DEPLOYMENT_APPSRV_TYPE" "tomcat" #Server type

      env_var "DEPLOYMENT_BUILD_URL" "$(dirname ${BUILD_URL})"

      env_var "DEPLOYMENT_ADDONS_MANAGER_VERSION" "1.0.0-RC4" #Add-ons Manager to use      

      configurable_env_var "REPOSITORY_SERVER_BASE_URL" "https://repository.exoplatform.org"
      configurable_env_var "REPOSITORY_USERNAME" ""
      configurable_env_var "REPOSITORY_PASSWORD" ""

      env_var "DEPLOYMENT_CRASH_ENABLED" false

      configurable_env_var "DEPLOYMENT_ES_ENABLED" true

      env_var "DEPLOYMENT_ONLYOFFICE_DOCUMENTSERVER_ENABLED" false
      configurable_env_var "DEPLOYMENT_ONLYOFFICE_SECRET" "$(uuidgen | sha256sum | awk '{ print $1 }')"
      configurable_env_var "DEPLOYMENT_ONLYOFFICE_LINK_SECRET" "$(uuidgen | sha256sum | awk '{ print $1 }')"

      configurable_env_var "DEPLOYMENT_JMX_READONLY_PASSWORD" "$(getrandomstring)"
      configurable_env_var "DEPLOYMENT_JMX_READWRITE_PASSWORD" "$(getrandomstring)"

      configurable_env_var "DEPLOYMENT_LDAP_ENABLED" false
      configurable_env_var "DEPLOYMENT_LDAP_IMAGE" "osixia/openldap"
      configurable_env_var "DEPLOYMENT_LDAP_IMAGE_VERSION" "2.6.15"
      # USER_DIRECTORY should have LDAP/MSAD as values
      configurable_env_var "USER_DIRECTORY" "LDAP"
      configurable_env_var "DEPLOYMENT_AD_HOST" "localhost"
      configurable_env_var "DEPLOYMENT_AD_PORT" "389"
      configurable_env_var "USER_DIRECTORY_BASE_DN" "dc=exoplatform,dc=com"
      configurable_env_var "GROUP_DIRECTORY_BASE_DN" ""
      configurable_env_var "USER_DIRECTORY_ADMIN_DN" "cn=admin,dc=exoplatform,dc=com"
      configurable_env_var "USER_DIRECTORY_ADMIN_PASSWORD" "exo"
      # Iframely
      configurable_env_var "DEPLOYMENT_IFRAMELY_ENABLED" false
      configurable_env_var "DEPLOYMENT_IFRAMELY_IMAGE" "exoplatform/iframely"
      configurable_env_var "DEPLOYMENT_IFRAMELY_IMAGE_VERSION" "v2.5.1"

      configurable_env_var "DEPLOYMENT_MAILPIT_ENABLED" false
      configurable_env_var "DEPLOYMENT_MAILPIT_IMAGE" "axllent/mailpit"
      configurable_env_var "DEPLOYMENT_MAILPIT_IMAGE_VERSION" "v1.35.1"

      # Matrix
      configurable_env_var "DEPLOYMENT_MATRIX_ENABLED" false
      configurable_env_var "DEPLOYMENT_MATRIX_IMAGE" "matrixdotorg/synapse"
      configurable_env_var "DEPLOYMENT_MATRIX_ADMIN_USERNAME" "root"
      configurable_env_var "DEPLOYMENT_MATRIX_ADMIN_PASSWORD" "$(fqdn_rand_string 32 'admin-password' ${INSTANCE_KEY})"
      configurable_env_var "DEPLOYMENT_MATRIX_REGISTRATION_SHARED_KEY" "$(fqdn_rand_string 32 'reg-secret' ${INSTANCE_KEY})"
      configurable_env_var "DEPLOYMENT_MATRIX_JWT_SECRET" "$(fqdn_rand_string 32 'jwt-secret' ${INSTANCE_KEY})"
      configurable_env_var "DEPLOYMENT_MATRIX_MACARON_SECRET_KEY" "$(fqdn_rand_string 64 'macaroon-secret"' ${INSTANCE_KEY})"
      configurable_env_var "DEPLOYMENT_MATRIX_FORM_SECRET" "$(fqdn_rand_string 32 'form-secret' ${INSTANCE_KEY})"

      # Clamav
      configurable_env_var "DEPLOYMENT_CLAMAV_ENABLED" false
      configurable_env_var "DEPLOYMENT_CLAMAV_IMAGE" "clamav/clamav"
      configurable_env_var "DEPLOYMENT_CLAMAV_IMAGE_VERSION" "1.5.5"
      
      # AI-Ollama
      configurable_env_var "DEPLOYMENT_AI_ENABLED" false
      configurable_env_var "DEPLOYMENT_AI_IMAGE" "ollama/ollama"
      configurable_env_var "DEPLOYMENT_AI_IMAGE_VERSION" "0.32.1"
      configurable_env_var "DEPLOYMENT_AI_OLLAMA_MEM_LIMIT" "8g"
      configurable_env_var "DEPLOYMENT_AI_OLLAMA_CPU_LIMIT" "4"
      configurable_env_var "DEPLOYMENT_AI_OLLAMA_NUM_PARALLEL" "4"
      configurable_env_var "DEPLOYMENT_AI_OLLAMA_KEEP_ALIVE" "5m"

      configurable_env_var "DEPLOYMENT_FRONTAIL_ENABLED" false
      configurable_env_var "DEPLOYMENT_FRONTAIL_IMAGE" "hbenali/frontail"
      configurable_env_var "DEPLOYMENT_FRONTAIL_IMAGE_VERSION" "2.39"

      configurable_env_var "DEPLOYMENT_KEYCLOAK_ENABLED" false
      configurable_env_var "DEPLOYMENT_KEYCLOAK_IMAGE" "quay.io/keycloak/keycloak"
      configurable_env_var "DEPLOYMENT_KEYCLOAK_IMAGE_VERSION" "26.8"
      # SAML, OPENID, or SAML,OPENID (both on the login page, which needs DEPLOYMENT_KEYCLOAK_SAML_LOGIN_PAGE=true)
      configurable_env_var "DEPLOYMENT_KEYCLOAK_MODE" "SAML"
      # SAML mode: keep the portal login page next to a "Sign in with SAML" button (exo-saml add-on, EXO-94422)
      configurable_env_var "DEPLOYMENT_KEYCLOAK_SAML_LOGIN_PAGE" false
      # ... and send the clients of these addresses (IPs, CIDR blocks, ranges, comma separated) straight to Keycloak
      configurable_env_var "DEPLOYMENT_KEYCLOAK_SAML_ENFORCED_IPS" ""
      # ... with the valve of the add-on, so that the logout of a user whose portal session expired still ends the Keycloak session (EXO-94871)
      configurable_env_var "DEPLOYMENT_KEYCLOAK_SAML_SESSION_VALVE" true

      configurable_env_var "DEPLOYMENT_CLOUDBEAVER_ENABLED" false
      configurable_env_var "DEPLOYMENT_CLOUDBEAVER_IMAGE" "exoplatform/cloudbeaver"
      configurable_env_var "DEPLOYMENT_CLOUDBEAVER_IMAGE_VERSION" "26.3.1-0"
      configurable_env_var "DEPLOYMENT_CLOUDBEAVER_READONLY" true
      configurable_env_var "DEPLOYMENT_CLOUDBEAVER_AI_CHAT_DISABLED" true

      configurable_env_var "DEPLOYMENT_LAM_ENABLED" false
      configurable_env_var "DEPLOYMENT_LAM_IMAGE" "ghcr.io/ldapaccountmanager/lam"
      configurable_env_var "DEPLOYMENT_LAM_IMAGE_VERSION" "stable"

      configurable_env_var "DEPLOYMENT_JITSI_ENABLED" false
      configurable_env_var "DEPLOYMENT_JITSI_MEM_LIMIT" 4g
      configurable_env_var "DEPLOYMENT_JITSI_JICOFO_XMX" 1g
      configurable_env_var "DEPLOYMENT_JITSI_JVB_XMX" 1g
      configurable_env_var "DEPLOYMENT_JITSI_IMAGE" "exoplatform/jitsi"
      configurable_env_var "DEPLOYMENT_JITSI_EXCALIDRAW_BACKEND_IMAGE_VERSION" "2026.10.0"

      # Jitsi secrets and passwords
      configurable_env_var "DEPLOYMENT_JITSI_EXO_JWT_SECRET" "$(fqdn_rand_string 32 'exo-jwt' ${INSTANCE_KEY})"
      configurable_env_var "DEPLOYMENT_JITSI_JIBRI_RECORDER_PASSWORD" "$(fqdn_rand_string 32 'jibri-recorder' ${INSTANCE_KEY})"
      configurable_env_var "DEPLOYMENT_JITSI_JIBRI_XMPP_PASSWORD" "$(fqdn_rand_string 32 'jibri-xmpp' ${INSTANCE_KEY})"
      configurable_env_var "DEPLOYMENT_JITSI_JICOFO_AUTH_PASSWORD" "$(fqdn_rand_string 32 'jicofo-auth"' ${INSTANCE_KEY})"
      configurable_env_var "DEPLOYMENT_JITSI_JICOFO_COMPONENT_SECRET" "$(fqdn_rand_string 32 'jicofo-component' ${INSTANCE_KEY})"
      configurable_env_var "DEPLOYMENT_JITSI_JVB_AUTH_PASSWORD" "$(fqdn_rand_string 32 'jvb-auth' ${INSTANCE_KEY})"
      configurable_env_var "DEPLOYMENT_JITSI_JWT_APP_SECRET" "$(fqdn_rand_string 32 'jwt-app' ${INSTANCE_KEY})"

      configurable_env_var "DEPLOYMENT_PG_UPGRADE_IMAGE" "tianon/postgres-upgrade"

      configurable_env_var "DEPLOYMENT_CALDAV_ENABLED" false
      configurable_env_var "DEPLOYMENT_CALDAV_IMAGE" "ckulka/baikal"
      configurable_env_var "DEPLOYMENT_CALDAV_IMAGE_VERSION" "nginx-php8.2"
      configurable_env_var "DEPLOYMENT_CALDAV_ADMIN_PASSWORD" "ba1kalAdm1n"
      configurable_env_var "DEPLOYMENT_CALDAV_CALENDAR_USERNAME" "calendar"
      configurable_env_var "DEPLOYMENT_CALDAV_CALENDAR_PASSWORD" "ba1kalUs3r"
      configurable_env_var "DEPLOYMENT_CALDAV_TIMEZONE" "UTC"
      configurable_env_var "DEPLOYMENT_CALDAV_DB_ENCRYPTION_KEY" ""

      configurable_env_var "DEPLOYMENT_DEBUG_ENABLED" false
      # By default the JDWP port is not exposed : it is reachable through the (authenticated) instance vhost at /debug-ws
      configurable_env_var "DEPLOYMENT_DEBUG_EXPOSE_PORT" false
      configurable_env_var "DEPLOYMENT_DEBUGPROXY_IMAGE" "ghcr.io/vi/websocat"
      configurable_env_var "DEPLOYMENT_DEBUGPROXY_IMAGE_VERSION" "v1.14.2"
      configurable_env_var "DEPLOYMENT_DEV_ENABLED" false
      configurable_env_var "DEPLOYMENT_CONTINUOUS_ENABLED" false

      configurable_env_var "DEPLOYMENT_J2CLI_IMAGE" "exoplatform/j2cli"
      configurable_env_var "DEPLOYMENT_J2CLI_VERSION" "2.0.0"

      configurable_env_var "DEPLOYMENT_CHAT_INTERMEDIATE_MONGODB_UPGRADE_VERSIONS" ""
      
      configurable_env_var "DEPLOYMENT_ES7_MIGRATION_ENABLED" false
      configurable_env_var "DEPLOYMENT_GZIP_ENABLED" false
      configurable_env_var "DEPLOYMENT_LOGBACK_LOGGERS" ""
      configurable_env_var "DEPLOYMENT_UPLOAD_MAX_FILE_SIZE" "200"
      configurable_env_var "DEPLOYMENT_STAGING_ENABLED" false
      configurable_env_var "DEPLOYMENT_SELFSIGNEDCERTS_HOSTS" ""

      configurable_env_var "DEPLOYMENT_CERTBOT_ENABLED" false
      configurable_env_var "DEPLOYMENT_CERTBOT_CERT_EXPIRE_PERIOD" "2592000" # 30 days
      configurable_env_var "DEPLOYMENT_CERTBOT_ACME_SERVER" "https://acme-v02.api.letsencrypt.org/directory"
      configurable_env_var "DEPLOYMENT_CERTBOT_EAB_KID" ""
      configurable_env_var "DEPLOYMENT_CERTBOT_EAB_HMAC_KEY" ""
      configurable_env_var "DEPLOYMENT_CERTBOT_FORCE_RENEWAL" false
      configurable_env_var "DEPLOYMENT_CERTBOT_UNDEPLOY_CERT_REMOVAL" true

      env_var "DEPLOYMENT_CERTBOT_CONFIG_FOLDER" "/etc/letsencrypt"
      env_var "DEPLOYMENT_CERTBOT_WEBROOT_PATH" "/srv/wwwcertbot"

      configurable_env_var "DEPLOYMENT_TOMCAT_UNPACK_WARS" true
    
      configurable_env_var "DS_FILENAME" "${PRODUCT_NAME}-${PRODUCT_BRANCH}"
      configurable_env_var "DS_TARGET_SERVER" ""

      if [[ "$DEPLOYMENT_ADDONS" =~ "exo-onlyoffice" ]]; then
        env_var "DEPLOYMENT_ONLYOFFICE_DOCUMENTSERVER_ENABLED" true
      fi

      if [ "${DS_FILENAME:-}" = "CURRENT" ]; then
        env_var "DS_FILENAME" "${INSTANCE_KEY}"
      fi

      configurable_env_var "INSTANCE_SSL_CERTIFICATE_FILE" "${APACHE_SSL_CERTIFICATE_FILE}"
      configurable_env_var "INSTANCE_SSL_CERTIFICATE_KEY_FILE"  "${APACHE_SSL_CERTIFICATE_KEY_FILE}"
      configurable_env_var "INSTANCE_DOMAIN" "" # Default one

      configurable_env_var "DEPLOYMENT_CMIS_IMAGE" "exoplatform/cmis-server"
      configurable_env_var "DEPLOYMENT_CMIS_IMAGE_VERSION" "1.0"
      configurable_env_var "DEPLOYMENT_CMIS_USERS_PASSWORD" ""
      
      # exo-cloud-drive can be used for gdrive, box, dropbox integration without the need for a cmis server.
      configurable_env_var "DEPLOYMENT_CMISSERVER_ENABLED" false

      if [[ "$DEPLOYMENT_ADDONS" =~ "exo-cloud-drive" ]] && "$DEPLOYMENT_CMISSERVER_ENABLED" ; then
        echo_info "DEPLOYMENT_CMISSERVER_ENABLED is $DEPLOYMENT_CMISSERVER_ENABLED and exo-cloud-drive is installed: CMIS server will be deployed for CMIS integration."
      elif ! [[ "$DEPLOYMENT_ADDONS" =~ "exo-cloud-drive" ]] && "$DEPLOYMENT_CMISSERVER_ENABLED" ; then
        echo_warn "DEPLOYMENT_CMISSERVER_ENABLED is $DEPLOYMENT_CMISSERVER_ENABLED and exo-cloud-drive not installed:  No CMIS server will be deployed. Forcing DEPLOYMENT_CMISSERVER_ENABLED to false"
        configurable_env_var "DEPLOYMENT_CMISSERVER_ENABLED" false
      fi

      configurable_env_var "DEPLOYMENT_APACHE_HTTPS_ENABLED" false
      configurable_env_var "DEPLOYMENT_APACHE_HTTPSONLY_ENABLED" false
      configurable_env_var "DEPLOYMENT_APACHE_WEBSOCKET_ENABLED" true

      configurable_env_var "DEPLOYMENT_CHAT_ENABLED" false
      configurable_env_var "DEPLOYMENT_CHAT_EMBEDDED" true
      configurable_env_var "DEPLOYMENT_CHAT_MONGODB_HOSTNAME" "localhost"
      configurable_env_var "DEPLOYMENT_CHAT_SERVER_IMAGE" "exoplatform/chat-server"
      configurable_env_var "DEPLOYMENT_CHAT_SERVER_VERSION" "latest"
      if ${DEPLOYMENT_CHAT_EMBEDDED}; then
        configurable_env_var "DEPLOYMENT_CHAT_MONGODB_TYPE" "HOST"
        configurable_env_var "DEPLOYMENT_CHAT_MONGODB_PORT" "27017"
      else
        # For standalone we force docker mongodb
        configurable_env_var "DEPLOYMENT_CHAT_MONGODB_TYPE" "DOCKER"
      fi
      configurable_env_var "DEPLOYMENT_CHAT_MONGODB_IMAGE" "mongo"      

      configurable_env_var "DEPLOYMENT_SKIP_ACCOUNT_SETUP" false
      # A new 8.0+ instance gets a random root password unless told otherwise (an empty value is not telling). Not one that keeps
      # or restores data: the platform never records the setup of an instance that always skipped it, and would replace the
      # password of its root. Nor one that skips the setup.
      [ -n "${DEPLOYMENT_ROOT_PASSWORD_RANDOM:-}" ] || unset DEPLOYMENT_ROOT_PASSWORD_RANDOM
      if supports_root_password_bootstrap && starts_from_empty_data && [ "${DEPLOYMENT_SKIP_ACCOUNT_SETUP}" != "true" ]; then
        configurable_env_var "DEPLOYMENT_ROOT_PASSWORD_RANDOM" true
      else
        configurable_env_var "DEPLOYMENT_ROOT_PASSWORD_RANDOM" false
      fi
      validate_value DEPLOYMENT_ROOT_PASSWORD_RANDOM '^(true|false)$' "it must be true or false"
      configurable_env_var "DEPLOYMENT_ROOT_PASSWORD_FILE" ""
      validate_value DEPLOYMENT_ROOT_PASSWORD_FILE '^/[A-Za-z0-9._/+-]{1,200}$' "an absolute path made of letters, digits, '.', '_', '/', '+' and '-' only"
      restrict_root_password_options
      check_root_password_file
      configurable_env_var "DEPLOYMENT_DEPLOYMENT_SKIP_REGISTER" false

      configurable_env_var "DEPLOYMENT_LABELS" ""

      # Push notifications configuration
      # Enabled by default for
      #   - trial and enterprise editions
      #   - if the exo-push-notifications addon is present on the deployed addons
      if [[ "$DEPLOYMENT_ADDONS" =~ "exo-push-notifications" ]]; then
        env_var "DEPLOYMENT_PUSH_NOTIFICATIONS_ENABLED" true
      fi
      configurable_env_var "DEPLOYMENT_PUSH_NOTIFICATIONS_CONFIGURATION_FILE" ""

      env_var "ARTIFACT_GROUPID" ""
      env_var "ARTIFACT_ARTIFACTID" ""
      env_var "ARTIFACT_TIMESTAMP" ""
      env_var "ARTIFACT_CLASSIFIER" ""
      env_var "ARTIFACT_PACKAGING" "zip"

      if ${DEPLOYMENT_STAGING_ENABLED}; then
        env_var ARTIFACT_REPO_GROUP "staging"
      else
        env_var ARTIFACT_REPO_GROUP "public"
      fi

      # They are set by the script
      env_var "ARTIFACT_DATE" ""
      env_var "ARTIFACT_REPO_URL" ""
      env_var "ARTIFACT_DL_URL" ""
      env_var "DEPLOYMENT_DATE" ""
      env_var "DEPLOYMENT_DIR" ""
      env_var "DEPLOYMENT_LOG_URL" ""
      env_var "DEPLOYMENT_LIVE_LOG_URL" ""
      env_var "DEPLOYMENT_LOG_PATH" ""
      env_var "DEPLOYMENT_JMX_URL" ""
      env_var "DEPLOYMENT_PID_FILE" ""
      env_var "DEPLOYMENT_LDAP_LINK" ""
      env_var "DEPLOYMENT_IFRAMELY_LINK" ""


      # Classifier to group together projects in the UI
      env_var PLF_BRANCH "UNKNOWN" # 3.0.x, 3.5.x, 4.0.x

      # More user friendly description
      env_var "PRODUCT_DESCRIPTION" "${PRODUCT_NAME}"

      # Datasets remote location
      env_var "DATASET_DATA_VALUES_ARCHIVE"    ""
      env_var "DATASET_DATA_INDEX_ARCHIVE"     ""
      env_var "DATASET_DB_ARCHIVE"             ""

      # To reuse patches between products
      env_var "TOMCAT_SETENV_SCRIPT_PRODUCT_NAME" "${PRODUCT_NAME}"
      env_var "PORTS_SERVER_PATCH_PRODUCT_NAME" "${PRODUCT_NAME}"
      env_var "JMX_SERVER_PATCH_PRODUCT_NAME" "${PRODUCT_NAME}"
      env_var "DB_SERVER_PATCH_PRODUCT_NAME" "${PRODUCT_NAME}"
      env_var "DB_GATEIN_PATCH_PRODUCT_NAME" "${PRODUCT_NAME}"
      env_var "EMAIL_GATEIN_PATCH_PRODUCT_NAME" "${PRODUCT_NAME}"
      env_var "JOD_GATEIN_PATCH_PRODUCT_NAME" "${PRODUCT_NAME}"
      env_var "LDAP_GATEIN_PATCH_PRODUCT_NAME" "${PRODUCT_NAME}"
      env_var "SET_ENV_PRODUCT_NAME" "${PRODUCT_NAME}"
      env_var "STANDALONE_PRODUCT_NAME" "${PRODUCT_NAME}"

      # Validate product and load artifact details
      # Be careful, this id should be no longer than 10 (because of mysql user name limit)
      case "${PRODUCT_NAME}" in
        gatein)
          env_var PRODUCT_DESCRIPTION "GateIn Community edition"
          case "${PRODUCT_BRANCH}" in
            "3.0.x" | "3.1.x" | "3.2.x" | "3.3.x" | "3.4.x")
              env_var ARTIFACT_GROUPID "org.exoplatform.portal"
              env_var ARTIFACT_ARTIFACTID "exo.portal.packaging.tomcat.pkg.tc6"
              env_var ARTIFACT_CLASSIFIER "bundle"
              env_var DEPLOYMENT_APPSRV_VERSION "6.0.35"
            ;;
            "4.0.x")
              env_var ARTIFACT_GROUPID "org.gatein.portal"
              env_var ARTIFACT_ARTIFACTID "portal.packaging"
              env_var ARTIFACT_CLASSIFIER "tomcat-distrib"
              env_var ARTIFACT_PACKAGING "tar.gz"
              env_var DEPLOYMENT_SERVER_SCRIPT "bin/catalina.sh"
              env_var DEPLOYMENT_DATABASE_ENABLED false
            ;;
            *)
            # 3.5.x and +
              env_var ARTIFACT_GROUPID "org.gatein.portal"
              env_var ARTIFACT_ARTIFACTID "exo.portal.packaging.tomcat.tomcat7"
              env_var ARTIFACT_CLASSIFIER "bundle"
            ;;
          esac
          case "${PRODUCT_BRANCH}" in
            "3.5.x")
              env_var PLF_BRANCH "4.1.x"
            ;;
            "3.6.x"|"3.7.x")
              env_var PLF_BRANCH "4.3.x"
            ;;
            "3.8.x"|"4.0.x")
              env_var PLF_BRANCH "4.x"
            ;;
          esac
        ;;
        exogtn)
          env_var PRODUCT_DESCRIPTION "GateIn eXo edition"
          case "${PRODUCT_BRANCH}" in
            "3.2.x")
              env_var PLF_BRANCH "3.5.x"
              env_var ARTIFACT_GROUPID "org.exoplatform.portal"
              env_var ARTIFACT_ARTIFACTID "exo.portal.packaging.assembly"
              env_var ARTIFACT_CLASSIFIER "tomcat"
            ;;
            "3.5.x")
              # for PLF 4.0.x and 4.1.x
              env_var PLF_BRANCH "4.0.x"
              env_var ARTIFACT_GROUPID "org.gatein.portal"
              env_var ARTIFACT_ARTIFACTID "exo.portal.packaging.tomcat.tomcat7"
              env_var ARTIFACT_CLASSIFIER "bundle"
            ;;
            "3.7.x")
              env_var PLF_BRANCH "4.x"
              env_var ARTIFACT_GROUPID "org.gatein.portal"
              env_var ARTIFACT_ARTIFACTID "exo.portal.packaging.tomcat.tomcat7"
              env_var ARTIFACT_CLASSIFIER "bundle"
            ;;
            "4.2.x")
              env_var PLF_BRANCH "4.2.x"
              env_var ARTIFACT_GROUPID "org.gatein.portal"
              env_var ARTIFACT_ARTIFACTID "exo.portal.packaging.tomcat.tomcat7"
              env_var ARTIFACT_CLASSIFIER "bundle"
            ;;
            *)
              echo_error "Product 'exogtn' not supported for versions != 3.2.x / 3.5.x / 3.7.x / 4.2.x Please create a SWF to modify acceptance."
              print_usage
              exit 1
            ;;
          esac
        ;;
        plf)
          env_var PRODUCT_DESCRIPTION "Platform SE"
          env_var ARTIFACT_GROUPID "org.exoplatform.platform"
          case "${PRODUCT_BRANCH}" in
            "3.0.x")
              env_var ARTIFACT_ARTIFACTID "exo.platform.packaging.assembly"
              env_var ARTIFACT_CLASSIFIER "tomcat"
            ;;
            "3.5.x")
              env_var ARTIFACT_ARTIFACTID "exo.platform.packaging.tomcat"
              env_var DEPLOYMENT_SERVER_SCRIPT "bin/catalina.sh"
            ;;
            *)
              # 4.0.x and +
              echo_error "Product 'plf' not supported for versions > 3.x. Please use plfcom or plfent."
              print_usage
              exit 1
            ;;
          esac
          env_var PLF_BRANCH "${PRODUCT_BRANCH}"
        ;;
        plftrial)
          case "${PRODUCT_BRANCH}" in
            "3.5.x")
              env_var PRODUCT_DESCRIPTION "Platform TE"
              env_var ARTIFACT_GROUPID "org.exoplatform.platform"
              env_var ARTIFACT_ARTIFACTID "exo.platform.packaging.trial"
              env_var DEPLOYMENT_SERVER_SCRIPT "bin/catalina.sh"
              env_var PORTS_SERVER_PATCH_PRODUCT_NAME "plf"
              env_var JMX_SERVER_PATCH_PRODUCT_NAME "plf"
              env_var DB_SERVER_PATCH_PRODUCT_NAME "plf"
              env_var DB_GATEIN_PATCH_PRODUCT_NAME "plf"
              env_var PLF_BRANCH "${PRODUCT_BRANCH}"
            ;;
            *)
              # 4.0.x and +
              echo_error "Product 'plftrial' not supported for versions > 3.x. Please use plfcom or plfent."
              print_usage
              exit 1
            ;;
          esac
        ;;
        meeds)
          env_var PRODUCT_DESCRIPTION "Meeds.io"
          env_var ARTIFACT_GROUPID "io.meeds.distribution"
          env_var ARTIFACT_ARTIFACTID "plf-community-tomcat-standalone"
          env_var DEPLOYMENT_SERVER_SCRIPT "bin/catalina.sh"
          env_var PLF_BRANCH "${PRODUCT_BRANCH}"
          env_var DEPLOYMENT_FORCE_JDBC_DRIVER_ADDON "false"
          if [[ "${PRODUCT_VERSION}" =~ ^(1.0|1.1|1.2) ]]; then
            env_var DEPLOYMENT_APPSRV_VERSION "8.5"
          elif [[ "${PRODUCT_VERSION}" =~ ^(1.3|1.4|1.5) ]]; then
            env_var "DEPLOYMENT_APPSRV_VERSION" "9.0"
          elif [[ "${PRODUCT_VERSION}" =~ ^(7.0|7.1|7.2) ]]; then
            env_var "DEPLOYMENT_APPSRV_VERSION" "10.0"
          elif [[ "${PRODUCT_VERSION}" =~ ^(7.3|8.0) ]]; then
            env_var "DEPLOYMENT_APPSRV_VERSION" "11.0"
          else 
            echo_error "Product version \"${PRODUCT_VERSION}\" not yet managed (Tomcat version)"
            exit 1
          fi
        ;;
        plfcom)
          env_var PRODUCT_DESCRIPTION "Platform CE"
          env_var DEPLOYMENT_SERVER_SCRIPT "bin/catalina.sh"
          env_var PLF_BRANCH "${PRODUCT_BRANCH}"
          case "${PRODUCT_BRANCH}" in
            "3.5.x")
              env_var ARTIFACT_GROUPID "org.exoplatform.platform"
              env_var ARTIFACT_ARTIFACTID "exo.platform.packaging.community"
              env_var PORTS_SERVER_PATCH_PRODUCT_NAME "plf"
              env_var JMX_SERVER_PATCH_PRODUCT_NAME "plf"
              env_var DB_SERVER_PATCH_PRODUCT_NAME "plf"
              env_var DB_GATEIN_PATCH_PRODUCT_NAME "plf"
              env_var DEPLOYMENT_APPSRV_VERSION "6.0.35"
            ;;
            *)
            # 4.0.x and +
              env_var ARTIFACT_GROUPID "org.exoplatform.platform.distributions"
              env_var ARTIFACT_ARTIFACTID "plf-community-tomcat-standalone"
              env_var PLF_BRANCH "${PRODUCT_BRANCH}"
            ;;
          esac
        ;;
        codefest)
          env_var PRODUCT_DESCRIPTION "Platform CE"
          env_var DEPLOYMENT_SERVER_SCRIPT "bin/catalina.sh"
          env_var PLF_BRANCH "CODEFEST"
          env_var ARTIFACT_GROUPID "org.exoplatform.platform.distributions"
          env_var ARTIFACT_ARTIFACTID "plf-community-tomcat-standalone"
        ;;
        plfdemo)
          env_var PRODUCT_DESCRIPTION "Platform 4.0 EE Public Demo"
          env_var ARTIFACT_REPO_GROUP "private"
          env_var ARTIFACT_GROUPID "com.exoplatform.demo"
          env_var ARTIFACT_ARTIFACTID "demo-login-enterprise-tomcat-standalone"
          env_var DEPLOYMENT_SERVER_SCRIPT "bin/catalina.sh"
          env_var PLF_BRANCH "${PRODUCT_BRANCH} Demo"
          env_var DEPLOYMENT_EXTENSIONS "acme,cmis,crash,ide,wai"
          env_var DEPLOYMENT_SKIP_ACCOUNT_SETUP true
        ;;
        plfent|plfentdemo)
          env_var PRODUCT_DESCRIPTION "Platform EE"
          if ${DEPLOYMENT_STAGING_ENABLED}; then
            env_var ARTIFACT_REPO_GROUP "staging"
          else
            env_var ARTIFACT_REPO_GROUP "private"
          fi
          env_var ARTIFACT_GROUPID "com.exoplatform.platform.distributions"
          env_var ARTIFACT_ARTIFACTID "plf-enterprise-tomcat-standalone"
          env_var DEPLOYMENT_SERVER_SCRIPT "bin/catalina.sh"
          if [ "${PRODUCT_NAME}" = "plfentdemo" ]; then
            env_var PLF_BRANCH "${PRODUCT_BRANCH} Demo"
          else
            env_var PLF_BRANCH "${PRODUCT_BRANCH}"
          fi
        ;;
        plfenteap)
          env_var PRODUCT_DESCRIPTION "Platform EE"
          env_var ARTIFACT_REPO_GROUP "private"
          env_var ARTIFACT_GROUPID "com.exoplatform.platform.distributions"
          env_var ARTIFACT_ARTIFACTID "plf-enterprise-jbosseap-standalone"
          env_var DEPLOYMENT_SERVER_SCRIPT "bin/standalone.sh"
          env_var DEPLOYMENT_APPSRV_TYPE "jbosseap"
          env_var DEPLOYMENT_SERVER_LOG_FILE "server.log"
          env_var PLF_BRANCH "${PRODUCT_BRANCH}"
        ;;
        # ID should be no longer than 10 (plfenttrial is too long)
        plfentrial)
          # Platform EE + chat, remote-edit, site-template, task, video
          env_var PRODUCT_DESCRIPTION "Platform EE Trial"
          env_var ARTIFACT_REPO_GROUP "private"
          env_var ARTIFACT_GROUPID "com.exoplatform.platform.distributions"
          env_var ARTIFACT_ARTIFACTID "plf-enterprise-trial-tomcat-standalone"
          env_var ARTIFACT_CLASSIFIER "trial"
          env_var DEPLOYMENT_SERVER_SCRIPT "bin/catalina.sh"
          env_var PLF_BRANCH "${PRODUCT_BRANCH}"
          env_var DEPLOYMENT_CHAT_ENABLED true
        ;;
        plfsales)
          env_var ARTIFACT_REPO_GROUP "private"
          env_var ARTIFACT_GROUPID "com.exoplatform.platform.distributions"
          env_var DEPLOYMENT_SERVER_SCRIPT "bin/catalina.sh"
          env_var PLF_BRANCH "${PRODUCT_BRANCH}"
          env_var DEPLOYMENT_SKIP_REGISTER true
          case "${PRODUCT_BRANCH}" in
            "4.4.x")
              env_var PRODUCT_DESCRIPTION "Platform EE Trial"
              env_var ARTIFACT_ARTIFACTID "plf-enterprise-trial-tomcat-standalone"
              env_var ARTIFACT_CLASSIFIER "trial"
              env_var DEPLOYMENT_CHAT_ENABLED true
            ;;
            "5.0.x")
              env_var PRODUCT_DESCRIPTION "Platform EE Trial"
              env_var ARTIFACT_ARTIFACTID "plf-enterprise-trial-tomcat-standalone"
              env_var ARTIFACT_CLASSIFIER "trial"
              env_var DEPLOYMENT_CHAT_ENABLED true
            ;;
            "5.1.x")
              env_var PRODUCT_DESCRIPTION "Platform EE Trial"
              env_var ARTIFACT_ARTIFACTID "plf-enterprise-trial-tomcat-standalone"
              env_var ARTIFACT_CLASSIFIER "trial"
              env_var DEPLOYMENT_CHAT_ENABLED true
            ;;
            "5.2.x")
              env_var PRODUCT_DESCRIPTION "Platform EE Trial"
              env_var ARTIFACT_ARTIFACTID "plf-enterprise-trial-tomcat-standalone"
              env_var DEPLOYMENT_CHAT_ENABLED true
            ;;
            *)
              # 5.3.x and +
              env_var PRODUCT_DESCRIPTION "Platform EE"
              env_var ARTIFACT_ARTIFACTID "plf-enterprise-tomcat-standalone"
            ;;
          esac
        ;;
        addonchat)
          env_var PRODUCT_DESCRIPTION "Platform 4.0 EE + Chat eXo Addon"
          env_var ARTIFACT_REPO_GROUP "private"
          env_var ARTIFACT_GROUPID "com.exoplatform.addons.chat.distribution"
          env_var ARTIFACT_ARTIFACTID "plf-enterprise-chat-tomcat-standalone"
          env_var DEPLOYMENT_SERVER_SCRIPT "bin/catalina.sh"
          env_var PLF_BRANCH "${PRODUCT_BRANCH} Demo"
          env_var DEPLOYMENT_EXTENSIONS "crash,ide,chat"
          env_var DEPLOYMENT_CHAT_ENABLED true
        ;;
        compint)
          env_var PRODUCT_DESCRIPTION           "eXo Company Intranet"
          env_var ARTIFACT_REPO_GROUP           "cp"
          env_var ARTIFACT_GROUPID              "com.exoplatform.intranet"
          # 4.0.x and +
          env_var ARTIFACT_ARTIFACTID           "company-intranet-package"
          env_var PLF_BRANCH                    "COMPANY"
          env_var DEPLOYMENT_SERVER_SCRIPT      "bin/catalina.sh"
          env_var DEPLOYMENT_EXTENSIONS         "crash,ide,chat,newrelic"
          env_var DEPLOYMENT_DB_TYPE      "MYSQL"
          env_var DEPLOYMENT_JVM_SIZE_MAX       "3g"
          env_var DEPLOYMENT_JVM_SIZE_MIN       "2g"
          env_var DEPLOYMENT_JVM_PERMSIZE_MAX   "512m"
          # Datasets remote location
          env_var DATASET_DATA_VALUES_ARCHIVE    "bckintranet@backup.exoplatform.org:/home/bckintranet/intranet-data-values-latest.tar.bz2"
          env_var DATASET_DATA_INDEX_ARCHIVE     "bckintranet@backup.exoplatform.org:/home/bckintranet/intranet-data-index-latest.tar.bz2"
          env_var DATASET_DB_ARCHIVE             "bckintranet@backup.exoplatform.org:/home/bckintranet/intranet-db-latest.tar.bz2"
        ;;
        community)
          env_var PRODUCT_DESCRIPTION           "eXo Community Website"
          env_var ARTIFACT_REPO_GROUP           "cp"
          env_var ARTIFACT_GROUPID              "org.exoplatform.community"
          # 4.0.x and +
          env_var ARTIFACT_ARTIFACTID           "exo-community-package"
          env_var PLF_BRANCH                    "COMPANY"
          env_var DEPLOYMENT_SERVER_SCRIPT      "bin/catalina.sh"
          env_var DEPLOYMENT_EXTENSIONS         "crash,ide,chat,newrelic"
          env_var DEPLOYMENT_DB_TYPE      "MYSQL"
          # Datasets remote location
          env_var DATASET_DATA_VALUES_ARCHIVE   "bckcommunity@backup.exoplatform.org:/home/bckcommunity_pro05/community-data-values-latest.tar.bz2"
          env_var DATASET_DATA_INDEX_ARCHIVE    "bckcommunity@backup.exoplatform.org:/home/bckcommunity_pro05/community-data-index-latest.tar.bz2"
          env_var DATASET_DB_ARCHIVE            "bckcommunity@backup.exoplatform.org:/home/bckcommunity_pro05/community-db-latest.tar.bz2"
        ;;
        buypage)
          env_var PRODUCT_DESCRIPTION           "eXo Buy Page"
          env_var PLF_BRANCH                    "COMPANY"
          env_var ARTIFACT_REPO_GROUP           "private"
          env_var ARTIFACT_GROUPID              "com.exoplatform.buypage"
          env_var ARTIFACT_ARTIFACTID           "buy-page-package"
          env_var ARTIFACT_CLASSIFIER           "tomcat"
          env_var DEPLOYMENT_SERVER_SCRIPT      "bin/catalina.sh"
          env_var DEPLOYMENT_DATABASE_ENABLED   false
        ;;
        docs)
          env_var ARTIFACT_REPO_GROUP "private"
          env_var PRODUCT_DESCRIPTION "eXo Platform Documentations Website"
          env_var ARTIFACT_GROUPID "com.exoplatform.platform.documentation"
          env_var DEPLOYMENT_SERVER_SCRIPT "bin/catalina.sh"
          env_var DEPLOYMENT_DATABASE_ENABLED false
          case "${PRODUCT_BRANCH}" in
            "3.5.x")
              env_var PLF_BRANCH "3.5.x"
              env_var ARTIFACT_ARTIFACTID "platform-documentation-website-packaging"
            ;;
            "4.0.x")
              env_var PLF_BRANCH "4.0.x"
              env_var ARTIFACT_ARTIFACTID "platform-documentation-packaging"
            ;;
            "4.1.x")
              env_var PLF_BRANCH "4.1.x"
              env_var ARTIFACT_ARTIFACTID "platform-documentation-packaging"
            ;;
            "4.2.x")
              env_var PLF_BRANCH "4.2.x"
              env_var ARTIFACT_ARTIFACTID "platform-documentation-packaging"
            ;;
            "4.3.x")
              env_var PLF_BRANCH "4.3.x"
              env_var ARTIFACT_ARTIFACTID "platform-documentation-packaging"
            ;;
            *)
              env_var PLF_BRANCH "4.x"
              env_var ARTIFACT_ARTIFACTID "platform-documentation-packaging"
            ;;
          esac
        ;;
        *)
          echo_error "Invalid product \"${PRODUCT_NAME}\""
          print_usage
          exit 1
        ;;
      esac

      if [ -z "${INSTANCE_ID}" ]; then
        env_var "INSTANCE_DESCRIPTION" "${PRODUCT_DESCRIPTION} ${PRODUCT_VERSION}"
      else
        env_var "INSTANCE_DESCRIPTION" "${PRODUCT_DESCRIPTION} ${PRODUCT_VERSION} (${INSTANCE_ID})"
      fi

      # Elasticsearch Embedded default, Starting from PLF 6.2 / Meeds 1.2 ES Embedded is removed
        if [[ "${PRODUCT_VERSION}" =~ ^(6.2|6.3|6.4|6.5|1.2|1.3|1.4|1.5|7.0|7.1|7.2|7.3|8.0) ]]; then
          configurable_env_var "DEPLOYMENT_ES_EMBEDDED" false
          if ${DEPLOYMENT_ES_EMBEDDED}; then 
            echo_error "Product version \"${PRODUCT_VERSION}\" does not support Elasticsearch embedded mode!"
            exit 1
          fi
        else 
          configurable_env_var "DEPLOYMENT_ES_EMBEDDED" true
      fi
      
      if [[ "${PRODUCT_NAME}" =~ ^(meeds) ]]; then
        # specific configuration for meeds deployments
        # - Database drivers
        # - Default version for each supported database type
        if [[ "${PRODUCT_VERSION}" =~ ^(8.0) ]]; then
              env_var "DEPLOYMENT_FORCE_JDBC_DRIVER_ADDON" "true"
              env_var "DEPLOYMENT_ES_IMAGE" "elasticsearch"
              env_var "DEPLOYMENT_ES_IMAGE_VERSION" "9.4.5"
              env_var "DEPLOYMENT_MYSQL_DEFAULT_VERSION" "8.4.13.1" # Default version of the mysql server to use
              env_var "DEPLOYMENT_POSTGRESQL_DEFAULT_VERSION" "17" # Default version of the postgresql server to use
              env_var "DEPLOYMENT_MYSQL_ADDON_VERSION" "2.3.1" # Default version of the mysql driver addon to use
              env_var "DEPLOYMENT_POSTGRESQL_ADDON_VERSION" "2.5.6" # Default version of the jdbc postgresql driver addon to use
              configurable_env_var "DEPLOYMENT_MATRIX_IMAGE_VERSION" "v1.118.0"
        elif [[ "${PRODUCT_VERSION}" =~ ^(7.3) ]]; then
              env_var "DEPLOYMENT_FORCE_JDBC_DRIVER_ADDON" "true"
              env_var "DEPLOYMENT_ES_IMAGE" "elasticsearch"
              env_var "DEPLOYMENT_ES_IMAGE_VERSION" "9.4.5"
              env_var "DEPLOYMENT_MYSQL_DEFAULT_VERSION" "8.4.13.1" # Default version of the mysql server to use
              env_var "DEPLOYMENT_POSTGRESQL_DEFAULT_VERSION" "17" # Default version of the postgresql server to use
              env_var "DEPLOYMENT_MYSQL_ADDON_VERSION" "2.3.1" # Default version of the mysql driver addon to use
              env_var "DEPLOYMENT_POSTGRESQL_ADDON_VERSION" "2.5.6" # Default version of the jdbc postgresql driver addon to use
              configurable_env_var "DEPLOYMENT_MATRIX_IMAGE_VERSION" "v1.118.0"
        elif [[ "${PRODUCT_VERSION}" =~ ^(7.2) ]]; then
              env_var "DEPLOYMENT_FORCE_JDBC_DRIVER_ADDON" "true"
              env_var "DEPLOYMENT_ES_IMAGE" "elasticsearch"
              env_var "DEPLOYMENT_ES_IMAGE_VERSION" "8.18.8"
              env_var "DEPLOYMENT_MYSQL_DEFAULT_VERSION" "8.4.9" # Default version of the mysql server to use
              env_var "DEPLOYMENT_POSTGRESQL_DEFAULT_VERSION" "17" # Default version of the postgresql server to use
              env_var "DEPLOYMENT_MYSQL_ADDON_VERSION" "2.2.0" # Default version of the mysql driver addon to use
              env_var "DEPLOYMENT_POSTGRESQL_ADDON_VERSION" "2.5.3" # Default version of the jdbc postgresql driver addon to use
              configurable_env_var "DEPLOYMENT_MATRIX_IMAGE_VERSION" "v1.118.0"
        elif [[ "${PRODUCT_VERSION}" =~ ^(7.1) ]]; then
              env_var "DEPLOYMENT_FORCE_JDBC_DRIVER_ADDON" "true"
              env_var "DEPLOYMENT_ES_IMAGE" "elasticsearch"
              env_var "DEPLOYMENT_ES_IMAGE_VERSION" "8.14.3"
              env_var "DEPLOYMENT_MYSQL_DEFAULT_VERSION" "8.4.7" # Default version of the mysql server to use
              env_var "DEPLOYMENT_POSTGRESQL_DEFAULT_VERSION" "17" # Default version of the postgresql server to use
              env_var "DEPLOYMENT_MYSQL_ADDON_VERSION" "2.1.0" # Default version of the mysql driver addon to use
              env_var "DEPLOYMENT_POSTGRESQL_ADDON_VERSION" "2.5.1" # Default version of the jdbc postgresql driver addon to use
              configurable_env_var "DEPLOYMENT_MATRIX_IMAGE_VERSION" "v1.118.0"
        elif [[ "${PRODUCT_VERSION}" =~ ^(7.0) ]]; then
              env_var "DEPLOYMENT_FORCE_JDBC_DRIVER_ADDON" "true"
              env_var "DEPLOYMENT_ES_IMAGE" "elasticsearch"
              env_var "DEPLOYMENT_ES_IMAGE_VERSION" "8.14.3"
              env_var "DEPLOYMENT_MYSQL_DEFAULT_VERSION" "8.4.3" # Default version of the mysql server to use
              env_var "DEPLOYMENT_POSTGRESQL_DEFAULT_VERSION" "17" # Default version of the postgresql server to use
              env_var "DEPLOYMENT_MYSQL_ADDON_VERSION" "2.1.0" # Default version of the mysql driver addon to use
              env_var "DEPLOYMENT_POSTGRESQL_ADDON_VERSION" "2.5.0" # Default version of the jdbc postgresql driver addon to use
              configurable_env_var "DEPLOYMENT_MATRIX_IMAGE_VERSION" "v1.118.0"
        elif [[ "${PRODUCT_VERSION}" =~ ^(1.5) ]]; then
              env_var "DEPLOYMENT_FORCE_JDBC_DRIVER_ADDON" "true"
              env_var "DEPLOYMENT_ES_IMAGE" "exoplatform/elasticsearch"
              env_var "DEPLOYMENT_ES_IMAGE_VERSION" "2.0.3"
              env_var "DEPLOYMENT_MYSQL_DEFAULT_VERSION" "8.0.32" # Default version of the mysql server to use
              env_var "DEPLOYMENT_POSTGRESQL_DEFAULT_VERSION" "15" # Default version of the postgresql server to use
              env_var "DEPLOYMENT_MYSQL_ADDON_VERSION" "2.0.4" # Default version of the mysql driver addon to use
              env_var "DEPLOYMENT_POSTGRESQL_ADDON_VERSION" "2.3.0" # Default version of the jdbc postgresql driver addon to use
        elif [[ "${PRODUCT_VERSION}" =~ ^(1.4) ]]; then
              env_var "DEPLOYMENT_FORCE_JDBC_DRIVER_ADDON" "true"
              env_var "DEPLOYMENT_ES_IMAGE" "exoplatform/elasticsearch"
              env_var "DEPLOYMENT_ES_IMAGE_VERSION" "2.0.3"
              env_var "DEPLOYMENT_MYSQL_DEFAULT_VERSION" "8.0.31" # Default version of the mysql server to use
              env_var "DEPLOYMENT_POSTGRESQL_DEFAULT_VERSION" "15" # Default version of the postgresql server to use
              env_var "DEPLOYMENT_MYSQL_ADDON_VERSION" "2.0.4" # Default version of the mysql driver addon to use
              env_var "DEPLOYMENT_POSTGRESQL_ADDON_VERSION" "2.3.0" # Default version of the jdbc postgresql driver addon to use
        elif [[ "${PRODUCT_VERSION}" =~ ^(1.3) ]]; then
              env_var "DEPLOYMENT_FORCE_JDBC_DRIVER_ADDON" "false"
              env_var "DEPLOYMENT_ES_IMAGE" "exoplatform/elasticsearch"
              env_var "DEPLOYMENT_ES_IMAGE_VERSION" "2.0.3"
              env_var "DEPLOYMENT_MYSQL_DEFAULT_VERSION" "8.0.28" # Default version of the mysql server to use
              env_var "DEPLOYMENT_POSTGRESQL_DEFAULT_VERSION" "14" # Default version of the postgresql server to use
              env_var "DEPLOYMENT_POSTGRESQL_DRIVER_VERSION" "42.3.3"
              env_var "DEPLOYMENT_MYSQL_DRIVER_VERSION" "8.0.28"
        elif [[ "${PRODUCT_VERSION}" =~ ^(1.2) ]]; then
              env_var "DEPLOYMENT_FORCE_JDBC_DRIVER_ADDON" "false"
              env_var "DEPLOYMENT_ES_IMAGE" "exoplatform/elasticsearch"
              env_var "DEPLOYMENT_ES_IMAGE_VERSION" "2.0.2"
              env_var "DEPLOYMENT_MYSQL_DEFAULT_VERSION" "8.0.28" # Default version of the mysql server to use
              env_var "DEPLOYMENT_POSTGRESQL_DEFAULT_VERSION" "13" # Default version of the postgresql server to use
              env_var "DEPLOYMENT_POSTGRESQL_DRIVER_VERSION" "42.2.18"
              env_var "DEPLOYMENT_MYSQL_DRIVER_VERSION" "8.0.21"
        elif [[ "${PRODUCT_VERSION}" =~ ^(1.1) ]]; then
              env_var "DEPLOYMENT_FORCE_JDBC_DRIVER_ADDON" "false"
              env_var "DEPLOYMENT_ES_IMAGE" "exoplatform/elasticsearch"
              env_var "DEPLOYMENT_ES_IMAGE_VERSION" "1.2.3"
              env_var "DEPLOYMENT_MYSQL_DEFAULT_VERSION" "8.0.28" # Default version of the mysql server to use
              env_var "DEPLOYMENT_POSTGRESQL_DEFAULT_VERSION" "13" # Default version of the postgresql server to use
              env_var "DEPLOYMENT_POSTGRESQL_DRIVER_VERSION" "42.2.18"
              env_var "DEPLOYMENT_MYSQL_DRIVER_VERSION" "8.0.28"
        elif [[ "${PRODUCT_VERSION}" =~ ^(1.0) ]]; then
              env_var "DEPLOYMENT_FORCE_JDBC_DRIVER_ADDON" "false"
              env_var "DEPLOYMENT_ES_IMAGE" "exoplatform/elasticsearch"
              env_var "DEPLOYMENT_ES_IMAGE_VERSION" "1.2.3"
              env_var "DEPLOYMENT_MYSQL_DEFAULT_VERSION" "8.0.28" # Default version of the mysql server to use
              env_var "DEPLOYMENT_POSTGRESQL_DEFAULT_VERSION" "11" # Default version of the postgresql server to use
              env_var "DEPLOYMENT_POSTGRESQL_DRIVER_VERSION" "42.2.10"
              env_var "DEPLOYMENT_MYSQL_DRIVER_VERSION" "8.0.28"
        else 
              echo_error "Product version \"${PRODUCT_VERSION}\" not yet managed"
              exit 1
        fi
      fi
      
      if [[ "${PRODUCT_NAME}" =~ ^(plf) ]]; then
        # specific configuration for plf deployments
        # - Database drivers
        # - DEPLOYMENT_APPSRV_VERSION for JBoss & Tomcat
        # - Default version for each supported database type
        if [[ "${PRODUCT_BRANCH}" =~ ^(5.0|5.1|5.2|5.3|6.0|6.1|6.2|6.3|6.4|6.5|7.0|7.1|7.2|7.3|8.0) ]]; then
          env_var "DEPLOYMENT_FORCE_JDBC_DRIVER_ADDON" "true"
          env_var "DEPLOYMENT_SQLSERVER_DRIVER_GROUPID" "com.microsoft.sqlserver"
          env_var "DEPLOYMENT_SQLSERVER_DRIVER_ARTIFACTID" "mssql-jdbc"
          env_var "DEPLOYMENT_SQLSERVER_DRIVER_REPO" "public"

          # Oracle driver is the same for 5.0 / 5.1 / 5.2
          env_var "DEPLOYMENT_ORACLE_ADDON_VERSION" "1.1.0" # Default version of the oracle jdbc driver addon to use
          env_var "DEPLOYMENT_ORACLE_DRIVER_VERSION" "12.2.0.1"

          # for differences between 5.0 / 5.1 / 5.2 / 5.3 (tomcat and jboss)
          if [[ "${PRODUCT_VERSION}" =~ ^(5.0) ]]; then
              env_var "DEPLOYMENT_ES_IMAGE" "exoplatform/elasticsearch"
              env_var "DEPLOYMENT_ES_IMAGE_VERSION" "1.1.0"
              env_var "DEPLOYMENT_CHAT_MONGODB_VERSION" "3.4"

              env_var "DEPLOYMENT_MYSQL_ADDON_VERSION" "1.1.0" # Default version of the mysql driver addon to use
              env_var "DEPLOYMENT_MYSQL_DRIVER_VERSION" "5.1.44" #Default version used to download additional mysql driver
              env_var "DEPLOYMENT_POSTGRESQL_ADDON_VERSION" "1.1.0" # Default version of the jdbc postgresql driver addon to use
              env_var "DEPLOYMENT_POSTGRESQL_DRIVER_VERSION" "42.1.4" #Default version used to download additional postgresql driver
              env_var "DEPLOYMENT_SQLSERVER_ADDON_VERSION" "1.1.0" # Default version of the sqlserver jdbc driver addon to use
              env_var "DEPLOYMENT_SQLSERVER_DRIVER_VERSION" "6.2.2.jre8"

              env_var "DEPLOYMENT_MYSQL_DEFAULT_VERSION" "5.7" # Default version of the mysql server to use
              env_var "DEPLOYMENT_POSTGRESQL_DEFAULT_VERSION" "9.6" # Default version of the postgresql server to use
              env_var "DEPLOYMENT_ORACLE_DEFAULT_VERSION" "12cR2_plf" # Default version of the oracle server to use
              env_var "DEPLOYMENT_SQLSERVER_DEFAULT_VERSION" "2014express" # Default version of the sqlserver server to use

          elif [[ "${PRODUCT_VERSION}" =~ ^(5.1) ]]; then
              env_var "DEPLOYMENT_ES_IMAGE" "exoplatform/elasticsearch"
              env_var "DEPLOYMENT_ES_IMAGE_VERSION" "1.2.0"
              env_var "DEPLOYMENT_CHAT_MONGODB_VERSION" "3.6"

              env_var "DEPLOYMENT_MYSQL_ADDON_VERSION" "1.2.0" # Default version of the mysql driver addon to use
              env_var "DEPLOYMENT_MYSQL_DRIVER_VERSION" "5.1.46" #Default version used to download additional mysql driver
              env_var "DEPLOYMENT_POSTGRESQL_ADDON_VERSION" "1.2.0" # Default version of the jdbc postgresql driver addon to use
              env_var "DEPLOYMENT_POSTGRESQL_DRIVER_VERSION" "42.2.2" #Default version used to download additional postgresql driver
              env_var "DEPLOYMENT_SQLSERVER_ADDON_VERSION" "1.2.0" # Default version of the sqlserver jdbc driver addon to use
              env_var "DEPLOYMENT_SQLSERVER_DRIVER_VERSION" "6.4.0.jre8"

              env_var "DEPLOYMENT_MYSQL_DEFAULT_VERSION" "5.7" # Default version of the mysql server to use
              env_var "DEPLOYMENT_POSTGRESQL_DEFAULT_VERSION" "10" # Default version of the postgresql server to use
              env_var "DEPLOYMENT_ORACLE_DEFAULT_VERSION" "12cR2_plf" # Default version of the oracle server to use
              env_var "DEPLOYMENT_SQLSERVER_DEFAULT_VERSION" "2017-CU2" # Default version of the sqlserver server to use

          elif [[ "${PRODUCT_VERSION}" =~ ^(5.2) ]]; then
              env_var "DEPLOYMENT_ES_IMAGE" "exoplatform/elasticsearch"
              env_var "DEPLOYMENT_ES_IMAGE_VERSION" "1.2.1"
              env_var "DEPLOYMENT_CHAT_MONGODB_VERSION" "4.0"

              env_var "DEPLOYMENT_MYSQL_ADDON_VERSION" "1.3.0" # Default version of the mysql driver addon to use
              env_var "DEPLOYMENT_MYSQL_DRIVER_VERSION" "5.1.47" #Default version used to download additional mysql driver
              env_var "DEPLOYMENT_POSTGRESQL_ADDON_VERSION" "1.3.0" # Default version of the jdbc postgresql driver addon to use
              env_var "DEPLOYMENT_POSTGRESQL_DRIVER_VERSION" "42.2.5" #Default version used to download additional postgresql driver
              env_var "DEPLOYMENT_SQLSERVER_ADDON_VERSION" "1.2.0" # Default version of the sqlserver jdbc driver addon to use
              env_var "DEPLOYMENT_SQLSERVER_DRIVER_VERSION" "6.4.0.jre8"

              env_var "DEPLOYMENT_MYSQL_DEFAULT_VERSION" "5.7" # Default version of the mysql server to use
              env_var "DEPLOYMENT_POSTGRESQL_DEFAULT_VERSION" "10" # Default version of the postgresql server to use
              env_var "DEPLOYMENT_ORACLE_DEFAULT_VERSION" "12cR2_plf" # Default version of the oracle server to use
              env_var "DEPLOYMENT_SQLSERVER_DEFAULT_VERSION" "2017-CU2" # Default version of the sqlserver server to use

              configurable_env_var "DEPLOYMENT_ONLYOFFICE_IMAGE" "onlyoffice/documentserver-ie"
              configurable_env_var "DEPLOYMENT_ONLYOFFICE_IMAGE_VERSION" "5.3.0.243" # Default version for Only Office docker image to use

          elif [[ "${PRODUCT_VERSION}" =~ ^(5.3) ]]; then
              env_var "DEPLOYMENT_ES_IMAGE" "exoplatform/elasticsearch"
              env_var "DEPLOYMENT_ES_IMAGE_VERSION" "1.2.3"
              env_var "DEPLOYMENT_CHAT_MONGODB_VERSION" "4.0"

              env_var "DEPLOYMENT_MYSQL_ADDON_VERSION" "1.4.1" # Default version of the mysql driver addon to use
              env_var "DEPLOYMENT_POSTGRESQL_ADDON_VERSION" "1.3.0" # Default version of the jdbc postgresql driver addon to use

              env_var "DEPLOYMENT_MYSQL_DEFAULT_VERSION" "5.7" # Default version of the mysql server to use
              env_var "DEPLOYMENT_POSTGRESQL_DEFAULT_VERSION" "10" # Default version of the postgresql server to use
          
              configurable_env_var "DEPLOYMENT_ONLYOFFICE_IMAGE" "onlyoffice/documentserver-ie"
              configurable_env_var "DEPLOYMENT_ONLYOFFICE_IMAGE_VERSION" "5.4.2.46" # Default version for Only Office docker image to use
          elif [[ "${PRODUCT_VERSION}" =~ ^(7.0) ]]; then
              env_var "DEPLOYMENT_ES_IMAGE" "elasticsearch"
              env_var "DEPLOYMENT_ES_IMAGE_VERSION" "8.14.3"
              env_var "DEPLOYMENT_CHAT_MONGODB_VERSION" "6.0"

              env_var "DEPLOYMENT_MYSQL_ADDON_VERSION" "2.1.0" # Default version of the mysql driver addon to use
              env_var "DEPLOYMENT_POSTGRESQL_ADDON_VERSION" "2.5.0" # Default version of the jdbc postgresql driver addon to use

              env_var "DEPLOYMENT_MYSQL_DEFAULT_VERSION" "8.4.3" # Default version of the mysql server to use
              env_var "DEPLOYMENT_POSTGRESQL_DEFAULT_VERSION" "17" # Default version of the postgresql server to use
              configurable_env_var "DEPLOYMENT_JITSI_IMAGE_VERSION" "stable-9457"
              configurable_env_var "DEPLOYMENT_MATRIX_IMAGE_VERSION" "v1.118.0"

              
              # TO DO Once onlyoffice/documentserver-ie:6.1 is released, switch to that image and use a fixed version
              configurable_env_var "DEPLOYMENT_ONLYOFFICE_IMAGE" "onlyoffice/documentserver"
              configurable_env_var "DEPLOYMENT_ONLYOFFICE_IMAGE_VERSION" "8.2.2" # Default version for Only Office docker image to use
              configurable_env_var "DEPLOYMENT_JITSI_CALL_IMAGE_VERSION" "latest"
          elif [[ "${PRODUCT_VERSION}" =~ ^(7.1) ]]; then
              env_var "DEPLOYMENT_ES_IMAGE" "elasticsearch"
              env_var "DEPLOYMENT_ES_IMAGE_VERSION" "8.14.3"
              env_var "DEPLOYMENT_CHAT_MONGODB_VERSION" "6.0"

              env_var "DEPLOYMENT_MYSQL_ADDON_VERSION" "2.1.0" # Default version of the mysql driver addon to use
              env_var "DEPLOYMENT_POSTGRESQL_ADDON_VERSION" "2.5.1" # Default version of the jdbc postgresql driver addon to use

              env_var "DEPLOYMENT_MYSQL_DEFAULT_VERSION" "8.4.7" # Default version of the mysql server to use
              env_var "DEPLOYMENT_POSTGRESQL_DEFAULT_VERSION" "17" # Default version of the postgresql server to use
              configurable_env_var "DEPLOYMENT_JITSI_IMAGE_VERSION" "stable-10431"
              configurable_env_var "DEPLOYMENT_MATRIX_IMAGE_VERSION" "v1.144.0"


              # TO DO Once onlyoffice/documentserver-ie:6.1 is released, switch to that image and use a fixed version
              configurable_env_var "DEPLOYMENT_ONLYOFFICE_IMAGE" "onlyoffice/documentserver"
              configurable_env_var "DEPLOYMENT_ONLYOFFICE_IMAGE_VERSION" "9.1.0" # Default version for Only Office docker image to use
              configurable_env_var "DEPLOYMENT_JITSI_CALL_IMAGE_VERSION" "latest"
          elif [[ "${PRODUCT_VERSION}" =~ ^(7.2) ]]; then
              env_var "DEPLOYMENT_ES_IMAGE" "elasticsearch"
              env_var "DEPLOYMENT_ES_IMAGE_VERSION" "8.18.8"
              env_var "DEPLOYMENT_CHAT_MONGODB_VERSION" "6.0"

              env_var "DEPLOYMENT_MYSQL_ADDON_VERSION" "2.2.0" # Default version of the mysql driver addon to use
              env_var "DEPLOYMENT_POSTGRESQL_ADDON_VERSION" "2.5.3" # Default version of the jdbc postgresql driver addon to use

              env_var "DEPLOYMENT_MYSQL_DEFAULT_VERSION" "8.4.9" # Default version of the mysql server to use
              env_var "DEPLOYMENT_POSTGRESQL_DEFAULT_VERSION" "17" # Default version of the postgresql server to use
              configurable_env_var "DEPLOYMENT_JITSI_IMAGE_VERSION" "stable-10888"
              configurable_env_var "DEPLOYMENT_MATRIX_IMAGE_VERSION" "v1.144.0"


              # TO DO Once onlyoffice/documentserver-ie:6.1 is released, switch to that image and use a fixed version
              configurable_env_var "DEPLOYMENT_ONLYOFFICE_IMAGE" "onlyoffice/documentserver"
              configurable_env_var "DEPLOYMENT_ONLYOFFICE_IMAGE_VERSION" "9.4.0" # Default version for Only Office docker image to use
              configurable_env_var "DEPLOYMENT_JITSI_CALL_IMAGE_VERSION" "latest"
          elif [[ "${PRODUCT_VERSION}" =~ ^(7.3) ]]; then
              env_var "DEPLOYMENT_ES_IMAGE" "elasticsearch"
              env_var "DEPLOYMENT_ES_IMAGE_VERSION" "9.4.5"

              env_var "DEPLOYMENT_MYSQL_ADDON_VERSION" "2.3.1" # Default version of the mysql driver addon to use
              env_var "DEPLOYMENT_POSTGRESQL_ADDON_VERSION" "2.5.6" # Default version of the jdbc postgresql driver addon to use

              env_var "DEPLOYMENT_MYSQL_DEFAULT_VERSION" "8.4.13.1" # Default version of the mysql server to use
              env_var "DEPLOYMENT_POSTGRESQL_DEFAULT_VERSION" "17" # Default version of the postgresql server to use
              configurable_env_var "DEPLOYMENT_JITSI_IMAGE_VERSION" "stable-11509-2"
              configurable_env_var "DEPLOYMENT_MATRIX_IMAGE_VERSION" "v1.165.0"

              # TO DO Once onlyoffice/documentserver-ie:6.1 is released, switch to that image and use a fixed version
              configurable_env_var "DEPLOYMENT_ONLYOFFICE_IMAGE" "onlyoffice/documentserver"
              configurable_env_var "DEPLOYMENT_ONLYOFFICE_IMAGE_VERSION" "10.0.0" # Default version for Only Office docker image to use
              configurable_env_var "DEPLOYMENT_JITSI_CALL_IMAGE_VERSION" "latest"
          elif [[ "${PRODUCT_VERSION}" =~ ^(8.0) ]]; then
              env_var "DEPLOYMENT_ES_IMAGE" "elasticsearch"
              env_var "DEPLOYMENT_ES_IMAGE_VERSION" "9.4.5"

              env_var "DEPLOYMENT_MYSQL_ADDON_VERSION" "2.3.1" # Default version of the mysql driver addon to use
              env_var "DEPLOYMENT_POSTGRESQL_ADDON_VERSION" "2.5.6" # Default version of the jdbc postgresql driver addon to use

              env_var "DEPLOYMENT_MYSQL_DEFAULT_VERSION" "8.4.13.1" # Default version of the mysql server to use
              env_var "DEPLOYMENT_POSTGRESQL_DEFAULT_VERSION" "17" # Default version of the postgresql server to use
              configurable_env_var "DEPLOYMENT_JITSI_IMAGE_VERSION" "stable-11509-2"
              configurable_env_var "DEPLOYMENT_MATRIX_IMAGE_VERSION" "v1.165.0"

              # TO DO Once onlyoffice/documentserver-ie:6.1 is released, switch to that image and use a fixed version
              configurable_env_var "DEPLOYMENT_ONLYOFFICE_IMAGE" "onlyoffice/documentserver"
              configurable_env_var "DEPLOYMENT_ONLYOFFICE_IMAGE_VERSION" "10.0.0" # Default version for Only Office docker image to use
              configurable_env_var "DEPLOYMENT_JITSI_CALL_IMAGE_VERSION" "latest"
          elif [[ "${PRODUCT_VERSION}" =~ ^(6.5) ]]; then
              env_var "DEPLOYMENT_ES_IMAGE" "exoplatform/elasticsearch"
              env_var "DEPLOYMENT_ES_IMAGE_VERSION" "2.1.0"
              env_var "DEPLOYMENT_CHAT_MONGODB_VERSION" "6.0"

              env_var "DEPLOYMENT_MYSQL_ADDON_VERSION" "2.0.5" # Default version of the mysql driver addon to use
              env_var "DEPLOYMENT_POSTGRESQL_ADDON_VERSION" "2.4.1" # Default version of the jdbc postgresql driver addon to use

              env_var "DEPLOYMENT_MYSQL_DEFAULT_VERSION" "8.0.33" # Default version of the mysql server to use
              env_var "DEPLOYMENT_POSTGRESQL_DEFAULT_VERSION" "15" # Default version of the postgresql server to use
              configurable_env_var "DEPLOYMENT_JITSI_IMAGE_VERSION" "stable-8719"

              
              # TO DO Once onlyoffice/documentserver-ie:6.1 is released, switch to that image and use a fixed version
              configurable_env_var "DEPLOYMENT_ONLYOFFICE_IMAGE" "onlyoffice/documentserver"
              configurable_env_var "DEPLOYMENT_ONLYOFFICE_IMAGE_VERSION" "7.5" # Default version for Only Office docker image to use
              configurable_env_var "DEPLOYMENT_JITSI_CALL_IMAGE_VERSION" "latest"
          elif [[ "${PRODUCT_VERSION}" =~ ^(6.4) ]]; then
              env_var "DEPLOYMENT_ES_IMAGE" "exoplatform/elasticsearch"
              env_var "DEPLOYMENT_ES_IMAGE_VERSION" "2.0.3"
              env_var "DEPLOYMENT_CHAT_MONGODB_VERSION" "4.4"

              env_var "DEPLOYMENT_MYSQL_ADDON_VERSION" "2.0.4" # Default version of the mysql driver addon to use
              env_var "DEPLOYMENT_POSTGRESQL_ADDON_VERSION" "2.3.0" # Default version of the jdbc postgresql driver addon to use

              env_var "DEPLOYMENT_MYSQL_DEFAULT_VERSION" "8.0.31" # Default version of the mysql server to use
              env_var "DEPLOYMENT_POSTGRESQL_DEFAULT_VERSION" "14" # Default version of the postgresql server to use
              configurable_env_var "DEPLOYMENT_JITSI_IMAGE_VERSION" "stable-8044-1"
              
              # TO DO Once onlyoffice/documentserver-ie:6.1 is released, switch to that image and use a fixed version
              configurable_env_var "DEPLOYMENT_ONLYOFFICE_IMAGE" "onlyoffice/documentserver"
              configurable_env_var "DEPLOYMENT_ONLYOFFICE_IMAGE_VERSION" "7.2" # Default version for Only Office docker image to use
              configurable_env_var "DEPLOYMENT_JITSI_CALL_IMAGE_VERSION" "1.3_latest"
          elif [[ "${PRODUCT_VERSION}" =~ ^(6.3) ]]; then
              env_var "DEPLOYMENT_ES_IMAGE" "exoplatform/elasticsearch"
              env_var "DEPLOYMENT_ES_IMAGE_VERSION" "2.0.3"
              env_var "DEPLOYMENT_CHAT_MONGODB_VERSION" "4.4"

              env_var "DEPLOYMENT_MYSQL_ADDON_VERSION" "2.0.3" # Default version of the mysql driver addon to use
              env_var "DEPLOYMENT_POSTGRESQL_ADDON_VERSION" "2.2.0" # Default version of the jdbc postgresql driver addon to use

              env_var "DEPLOYMENT_MYSQL_DEFAULT_VERSION" "8.0.28" # Default version of the mysql server to use
              env_var "DEPLOYMENT_POSTGRESQL_DEFAULT_VERSION" "14" # Default version of the postgresql server to use
              configurable_env_var "DEPLOYMENT_JITSI_IMAGE_VERSION" "stable-7001"
              
              # TO DO Once onlyoffice/documentserver-ie:6.1 is released, switch to that image and use a fixed version
              configurable_env_var "DEPLOYMENT_ONLYOFFICE_IMAGE" "onlyoffice/documentserver"
              configurable_env_var "DEPLOYMENT_ONLYOFFICE_IMAGE_VERSION" "7.0" # Default version for Only Office docker image to use
              configurable_env_var "DEPLOYMENT_JITSI_CALL_IMAGE_VERSION" "1.2_latest"
          elif [[ "${PRODUCT_VERSION}" =~ ^(6.2) ]]; then
              env_var "DEPLOYMENT_ES_IMAGE" "exoplatform/elasticsearch"
              env_var "DEPLOYMENT_ES_IMAGE_VERSION" "2.0.2"
              env_var "DEPLOYMENT_CHAT_MONGODB_VERSION" "4.2"

              env_var "DEPLOYMENT_MYSQL_ADDON_VERSION" "2.0.1" # Default version of the mysql driver addon to use
              env_var "DEPLOYMENT_POSTGRESQL_ADDON_VERSION" "2.1.0" # Default version of the jdbc postgresql driver addon to use

              env_var "DEPLOYMENT_MYSQL_DEFAULT_VERSION" "8.0.28" # Default version of the mysql server to use
              env_var "DEPLOYMENT_POSTGRESQL_DEFAULT_VERSION" "13" # Default version of the postgresql server to use
              configurable_env_var "DEPLOYMENT_JITSI_IMAGE_VERSION" "stable-7001"

              # TO DO Once onlyoffice/documentserver-ie:6.1 is released, switch to that image and use a fixed version
              configurable_env_var "DEPLOYMENT_ONLYOFFICE_IMAGE" "onlyoffice/documentserver"
              configurable_env_var "DEPLOYMENT_ONLYOFFICE_IMAGE_VERSION" "6.3" # Default version for Only Office docker image to use
              configurable_env_var "DEPLOYMENT_JITSI_CALL_IMAGE_VERSION" "1.1_latest"
          elif [[ "${PRODUCT_VERSION}" =~ ^(6.1) ]]; then
              env_var "DEPLOYMENT_ES_IMAGE" "exoplatform/elasticsearch"
              env_var "DEPLOYMENT_ES_IMAGE_VERSION" "1.2.3"
              env_var "DEPLOYMENT_CHAT_MONGODB_VERSION" "4.0"

              env_var "DEPLOYMENT_MYSQL_ADDON_VERSION" "2.0.1" # Default version of the mysql driver addon to use
              env_var "DEPLOYMENT_POSTGRESQL_ADDON_VERSION" "2.1.0" # Default version of the jdbc postgresql driver addon to use

              env_var "DEPLOYMENT_MYSQL_DEFAULT_VERSION" "8.0.28" # Default version of the mysql server to use
              env_var "DEPLOYMENT_POSTGRESQL_DEFAULT_VERSION" "13" # Default version of the postgresql server to use
              configurable_env_var "DEPLOYMENT_JITSI_IMAGE_VERSION" "stable-7001"

              # TO DO Once onlyoffice/documentserver-ie:6.1 is released, switch to that image and use a fixed version
              configurable_env_var "DEPLOYMENT_ONLYOFFICE_IMAGE" "onlyoffice/documentserver"
              configurable_env_var "DEPLOYMENT_ONLYOFFICE_IMAGE_VERSION" "6.1" # Default version for Only Office docker image to use
              configurable_env_var "DEPLOYMENT_JITSI_CALL_IMAGE_VERSION" "1.0_latest"
          elif [[ "${PRODUCT_VERSION}" =~ ^(6.0) ]]; then
              env_var "DEPLOYMENT_ES_IMAGE" "exoplatform/elasticsearch"
              env_var "DEPLOYMENT_ES_IMAGE_VERSION" "1.2.3"
              env_var "DEPLOYMENT_CHAT_MONGODB_VERSION" "4.0"

              env_var "DEPLOYMENT_MYSQL_ADDON_VERSION" "2.0.1" # Default version of the mysql driver addon to use
              env_var "DEPLOYMENT_POSTGRESQL_ADDON_VERSION" "2.0.0" # Default version of the jdbc postgresql driver addon to use

              env_var "DEPLOYMENT_MYSQL_DEFAULT_VERSION" "8.0.28" # Default version of the mysql server to use
              env_var "DEPLOYMENT_POSTGRESQL_DEFAULT_VERSION" "11" # Default version of the postgresql server to use

              configurable_env_var "DEPLOYMENT_ONLYOFFICE_IMAGE" "onlyoffice/documentserver-ie"
              configurable_env_var "DEPLOYMENT_ONLYOFFICE_IMAGE_VERSION" "5.4.2.46" # Default version for Only Office docker image to use
          else 
              echo_error "Product version \"${PRODUCT_VERSION}\" not yet managed"
              exit 1
          fi
            
          # For configuration differences between community and enterprise editions
          if [[ "${PRODUCT_NAME}" =~ ^(plfent|plfentrial|plfsales)$ ]]; then
            echo "set"
            env_var "DEPLOYMENT_PUSH_NOTIFICATIONS_ENABLED" true
            echo "${DEPLOYMENT_PUSH_NOTIFICATIONS_ENABLED}"
          fi

          # For configuration differences between tomcat and jboss
          if [[ "${PRODUCT_NAME}" =~ ^(plfcom|plfent|plfentrial|plfsales)$ ]]; then
            if [[ "${PRODUCT_VERSION}" =~ ^(5.0|5.1|5.2|5.3|6.0|6.1|6.2) ]]; then
              env_var "DEPLOYMENT_APPSRV_VERSION" "8.5"
            elif [[ "${PRODUCT_VERSION}" =~ ^(6.3|6.4|6.5) ]]; then
              env_var "DEPLOYMENT_APPSRV_VERSION" "9.0"
            elif [[ "${PRODUCT_VERSION}" =~ ^(7.0|7.1|7.2) ]]; then
              env_var "DEPLOYMENT_APPSRV_VERSION" "10.0"
            elif [[ "${PRODUCT_VERSION}" =~ ^(7.3|8.0) ]]; then
              env_var "DEPLOYMENT_APPSRV_VERSION" "11.0"
            else 
              echo_error "Product version \"${PRODUCT_VERSION}\" not yet managed (Tomcat version)"
              exit 1
            fi
          elif [[ "${PRODUCT_NAME}" =~ ^(plfenteap)$ ]]; then
            env_var "MYSQL_DB_DRIVER_OVERRIDE" "mysql-connector-java-${DEPLOYMENT_MYSQL_DRIVER_VERSION}.jar_com.mysql.jdbc.Driver_5_1"

            if [[ "${PRODUCT_VERSION}" =~ ^(5.0) ]]; then
              env_var "DEPLOYMENT_APPSRV_VERSION" "7.0"
            elif [[ "${PRODUCT_VERSION}" =~ ^(5.1|5.2) ]]; then
              env_var "DEPLOYMENT_APPSRV_VERSION" "7.1"
            else 
              echo_error "Product version \"${PRODUCT_VERSION}\" not yet managed (JBoss EAP version)"
              exit 1
            fi
          else 
            echo_error "Invalid product name \"${PRODUCT_NAME}\""
            exit 1
          fi
        elif [[ "${PRODUCT_BRANCH}" =~ ^4 ]]; then
          env_var "DEPLOYMENT_FORCE_JDBC_DRIVER_ADDON" "false"
          env_var "DEPLOYMENT_MYSQL_DRIVER_VERSION" "5.1.25" #Default version used to download additional mysql driver
          env_var "DEPLOYMENT_POSTGRESQL_ADDON_VERSION" "1.0.0" # Default version of the jdbc postgresql driver addon to use
          env_var "DEPLOYMENT_POSTGRESQL_DRIVER_VERSION" "9.4.1208" #Default version used to download additional postgresql driver
          env_var "DEPLOYMENT_ORACLE_DRIVER_VERSION" "12.1.0.1"
          env_var "DEPLOYMENT_SQLSERVER_DRIVER_GROUPID" "com.microsoft"
          env_var "DEPLOYMENT_SQLSERVER_DRIVER_ARTIFACTID" "sqljdbc"
          env_var "DEPLOYMENT_SQLSERVER_DRIVER_REPO" "private"
          env_var "DEPLOYMENT_SQLSERVER_DRIVER_VERSION" "4.0.2206.100"
          env_var "DEPLOYMENT_ES_IMAGE_VERSION" "0.5.0"

          env_var "DEPLOYMENT_MYSQL_DEFAULT_VERSION" "5.6" # Default version of the mysql server to use
          env_var "DEPLOYMENT_POSTGRESQL_DEFAULT_VERSION" "9.4" # Default version of the postgresql server to use
          env_var "DEPLOYMENT_ORACLE_DEFAULT_VERSION" "12cR1_plf" # Default version of the oracle server to use
          env_var "DEPLOYMENT_SQLSERVER_DEFAULT_VERSION" "2014express" # Default version of the sqlserver server to use

          if [[ "${PRODUCT_BRANCH}" =~ ^4.4. ]]; then
            if [[ "${PRODUCT_NAME}" =~ ^(plfcom|plfent|plfentrial|plfsales)$ ]]; then
              env_var "DEPLOYMENT_APPSRV_VERSION" "7.0"
            elif [[ "${PRODUCT_NAME}" =~ ^plfenteap$ ]]; then
              env_var "DEPLOYMENT_APPSRV_VERSION" "6.4"
            fi
          elif [[ "${PRODUCT_BRANCH}" =~ ^(4.[123].) ]]; then
            if [[ "${PRODUCT_NAME}" =~ ^(plfcom|plfent|plfentrial|plfsales)$ ]]; then
              env_var "DEPLOYMENT_APPSRV_VERSION" "7.0"
            elif [[ "${PRODUCT_NAME}" =~ ^plfenteap$ ]]; then
              env_var "DEPLOYMENT_APPSRV_VERSION" "6.2"
            fi
          elif [[ "${PRODUCT_BRANCH}" =~ ^(4.0.) ]]; then
            if [[ "${PRODUCT_NAME}" =~ ^(plfcom|plfent|plfsales)$ ]]; then
              env_var "DEPLOYMENT_APPSRV_VERSION" "7.0"
            elif [[ "${PRODUCT_NAME}" =~ ^plfenteap$ ]]; then
              env_var "DEPLOYMENT_APPSRV_VERSION" "6.1"
            fi
          fi
        else 
          echo_error "Invalid plf version \"${PRODUCT_BRANCH}\""
          exit 1
        fi
      fi

      # Keycloak SAML SP naming (7.2+): use gatein.sso.sp.* / gatein.sso.picketlink.* instead of gatein.sso.idp.*
      if [[ "${PRODUCT_VERSION}" =~ ^(7\.[2-9]|[89]\.|[1-9][0-9]\.) ]]; then
        env_var "DEPLOYMENT_SAML_SP_NAMING" "true"
      else
        env_var "DEPLOYMENT_SAML_SP_NAMING" "false"
      fi

      # The login page mode of the exo-saml add-on (the hybrid logout filter and the session valve) exists from 7.3: older versions
      # keep the SAML-only deployment, and refuse the options below instead of failing at startup on a missing class
      if [[ "${PRODUCT_VERSION}" =~ ^(7\.([3-9]|[1-9][0-9])|[89]\.|[1-9][0-9]\.) ]]; then
        env_var "DEPLOYMENT_SAML_LOGIN_PAGE_SUPPORTED" "true"
      else
        env_var "DEPLOYMENT_SAML_LOGIN_PAGE_SUPPORTED" "false"
      fi

      ## Global configuration checks
      if ${DEPLOYMENT_PUSH_NOTIFICATIONS_ENABLED:-} && [ -z "${DEPLOYMENT_PUSH_NOTIFICATIONS_CONFIGURATION_FILE}" ]; then
        echo_warn "Push notification are enabled but the firebase configuration file is not specified (\"DEPLOYMENT_PUSH_NOTIFICATIONS_CONFIGURATION_FILE\" property)"
      fi

    ;;
    list | start-all | stop-all | restart-all | undeploy-all)
    # Nothing to do
    ;;
    *)
      echo_error "Invalid action \"${ACTION}\""
      print_usage
      exit 1
    ;;
  esac

   do_get_plf_settings
   do_get_cmis_settings
   do_get_onlyoffice_settings
   do_get_ldap_settings
   do_get_iframely_settings
   do_get_mailpit_settings
   do_get_matrix_settings
   do_get_clamav_settings
   do_get_ai_settings
   do_get_frontail_settings
   do_get_debugproxy_settings
   do_get_keycloak_settings
   do_get_cloudbeaver_settings
   do_get_lam_settings
   do_get_jitsi_settings
   do_get_caldav_settings
   do_get_database_settings
   do_get_es_settings
   do_get_chat_settings
   do_get_certbot_settings
}

#
# Function that downloads the app server from nexus
#
do_download_server() {
  validate_env_var "DL_DIR"
  validate_env_var "PRODUCT_NAME"
  validate_env_var "PRODUCT_VERSION"
  validate_env_var "ARTIFACT_REPO_GROUP"
  validate_env_var "ARTIFACT_GROUPID"
  validate_env_var "ARTIFACT_ARTIFACTID"
  validate_env_var "ARTIFACT_PACKAGING"
  validate_env_var "ARTIFACT_CLASSIFIER"

  if ! ${ADT_OFFLINE}; then
    # Downloads the product from Nexus
    do_download_maven_artifact  \
   "${REPOSITORY_SERVER_BASE_URL}/${ARTIFACT_REPO_GROUP}" "${REPOSITORY_USERNAME}" "${REPOSITORY_PASSWORD}"  \
   "${ARTIFACT_GROUPID}" "${ARTIFACT_ARTIFACTID}" "${PRODUCT_VERSION}" "${ARTIFACT_PACKAGING}" "${ARTIFACT_CLASSIFIER}"  \
   "${DL_DIR}" "${PRODUCT_NAME}" "PRODUCT"
  else
    echo_warn "ADT is offline and won't try to download the server !"
  fi
  do_load_artifact_descriptor "${DL_DIR}" "${PRODUCT_NAME}" "${PRODUCT_VERSION}"
  env_var ARTIFACT_TIMESTAMP ${PRODUCT_ARTIFACT_TIMESTAMP}
  env_var ARTIFACT_DATE ${PRODUCT_ARTIFACT_DATE}
  env_var ARTIFACT_REPO_URL ${PRODUCT_ARTIFACT_URL}
  env_var ARTIFACT_LOCAL_PATH ${PRODUCT_ARTIFACT_LOCAL_PATH}
  env_var ARTIFACT_DL_URL $(do_build_url "${ACCEPTANCE_SCHEME}" "${ACCEPTANCE_HOST}" "${ACCEPTANCE_PORT}" "/downloads/${PRODUCT_NAME}-${ARTIFACT_TIMESTAMP}.${ARTIFACT_PACKAGING}")
  echo_info "Remove downloads older than 15 days ..."
  find ${DL_DIR} -type f -mtime +15 -exec rm {} \;
  echo_info "Remove broken symlinks ..."
  find -L ${DL_DIR} -type l -exec rm {} \;
  echo_info "Remove empty directories ..."
  find ${DL_DIR} -depth -empty -delete
}

do_download_dataset() {
  validate_env_var "DS_DIR"
  validate_env_var "PRODUCT_NAME"
  validate_env_var "PRODUCT_BRANCH"
  validate_env_var "INSTANCE_DESCRIPTION"
  echo_info "Updating local dataset for ${INSTANCE_DESCRIPTION} ${PRODUCT_BRANCH} from the storage server ..."
  if [ ! -z "${DATASET_DATA_VALUES_ARCHIVE}" ] && [ ! -z "${DATASET_DATA_INDEX_ARCHIVE}" ] && [ ! -z "${DATASET_DB_ARCHIVE}" ]; then
    mkdir -p ${DS_DIR}/${PRODUCT_NAME}-${PRODUCT_BRANCH}
    if rsync --ipv4 -e ssh --stats --temp-dir=${TMP_DIR} -aLP "${DATASET_DB_ARCHIVE%.tar.*}.tar.zst" ${DS_DIR}/${PRODUCT_NAME}-${PRODUCT_BRANCH}/db.tar.zst 2>/dev/null; then
      :
    else
      display_time rsync --ipv4 -e ssh --stats --temp-dir=${TMP_DIR} -aLP ${DATASET_DB_ARCHIVE} ${DS_DIR}/${PRODUCT_NAME}-${PRODUCT_BRANCH}/db.tar.bz2
    fi
    if rsync --ipv4 -e ssh --stats --temp-dir=${TMP_DIR} -aLP "${DATASET_DATA_INDEX_ARCHIVE%.tar.*}.tar.zst" ${DS_DIR}/${PRODUCT_NAME}-${PRODUCT_BRANCH}/index.tar.zst 2>/dev/null; then
      :
    else
      display_time rsync --ipv4 -e ssh --stats --temp-dir=${TMP_DIR} -aLP ${DATASET_DATA_INDEX_ARCHIVE} ${DS_DIR}/${PRODUCT_NAME}-${PRODUCT_BRANCH}/index.tar.bz2
    fi
    if rsync --ipv4 -e ssh --stats --temp-dir=${TMP_DIR} -aLP "${DATASET_DATA_VALUES_ARCHIVE%.tar.*}.tar.zst" ${DS_DIR}/${PRODUCT_NAME}-${PRODUCT_BRANCH}/values.tar.zst 2>/dev/null; then
      :
    else
      display_time rsync --ipv4 -e ssh --stats --temp-dir=${TMP_DIR} -aLP ${DATASET_DATA_VALUES_ARCHIVE} ${DS_DIR}/${PRODUCT_NAME}-${PRODUCT_BRANCH}/values.tar.bz2
    fi
  else
    echo_error "Datasets not configured"
    exit 1
  fi
  echo_info "Done"
}

# A failure is remembered instead of aborting: in a restart the instance is stopped at this point and must be started
do_transfer_dataset(){
  echo_info "DS_TARGET_SERVER is specified to ${DS_TARGET_SERVER}. Starting transfer..."
  if rsync -Pav -e "ssh -o StrictHostKeyChecking=accept-new" ${DS_DIR}/${DS_FILENAME}.tar.zst ${DS_TARGET_SERVER}:${DS_DIR}/${DS_FILENAME}.tar.zst; then
    echo_info "Transfer done."
  else
    DS_TRANSFER_FAILED=true
    echo_warn "Transfer to ${DS_TARGET_SERVER} failed (check its host key in known_hosts). The dataset stays in ${DS_DIR}."
  fi
}

# Called at the end of adt.sh: the job fails when the dataset did not reach its target
assert_dataset_transferred(){
  if [ "${DS_TRANSFER_FAILED:-false}" == "true" ]; then
    echo_error "The dataset was not transferred to ${DS_TARGET_SERVER}"
    exit 1
  fi
}

do_dump_dataset(){
  # System dependent settings
  if ${LINUX}; then
    env_var "TAR_COMPRESS_PRG" "--use-compress-prog=zstd"
    env_var "NICE_CMD" "nice -n 20 ionice -c2 -n7"
  else
    env_var "TAR_COMPRESS_PRG" ""
    env_var "NICE_CMD" "nice -n 20"
  fi

  if [ "${DS_FILENAME}" = "${PRODUCT_NAME}-${PRODUCT_BRANCH}" ]; then
    echo_warn "Dataset file name is set with default name behaviour, It is strictly recommended to define DS_FILENAME parameter containing only file name prefix (no extension)!"
  fi

  local _ds_old=""
  if [ -f ${DS_DIR}/${DS_FILENAME}.tar.zst ]; then
    echo_warn "A dataset ${DS_DIR}/${DS_FILENAME}.tar.zst already exists! You have 10 seconds to cancel this build to save this file. Otherwise, it is going to be removed!"
    sleep 10
    rm ${DS_DIR}/${DS_FILENAME}.tar.zst
    echo_info "File ${DS_DIR}/${DS_FILENAME}.tar.zst is removed!"
  fi
  if [ -f ${DS_DIR}/${DS_FILENAME}.tar.bz2 ]; then
    echo_warn "Removing legacy ${DS_DIR}/${DS_FILENAME}.tar.bz2 (replaced by .tar.zst)..."
    rm ${DS_DIR}/${DS_FILENAME}.tar.bz2
  fi

  local _dumpdir="${TMP_DIR}/dump-data.${INSTANCE_KEY}.${ACCEPTANCE_HOST}"
  [ -d ${_dumpdir} ] && sudo rm -rf ${_dumpdir}
  mkdir -p ${_dumpdir}/exo
  cp -rf ${DEPLOYMENT_DIR}/${DEPLOYMENT_DATA_DIR}/* ${_dumpdir}/exo
  # never ship a generated root password
  if [ -e "${_dumpdir}/exo/bootstrap/root-password" ]; then
    echo_warn "root never changed its generated password: note it, the dataset does not carry it"
  fi
  rm -rf "${_dumpdir:?}/exo/bootstrap"
  if ${DEPLOYMENT_CHAT_ENABLED}; then
    do_dump_chat_mongo_dataset "${_dumpdir}"
  fi
  if ${DEPLOYMENT_KEYCLOAK_ENABLED}; then
    do_dump_keycloak_dataset "${_dumpdir}"
  fi
  if ${DEPLOYMENT_MATRIX_ENABLED}; then
    do_dump_matrix_dataset "${_dumpdir}"
  fi
  mkdir -p ${_dumpdir}/codec
  if [ -f ${DEPLOYMENT_DIR}/${DEPLOYMENT_CODEC_DIR}/codeckey.txt ]; then
    echo_info "Backing up codec file ${DEPLOYMENT_DIR}/${DEPLOYMENT_CODEC_DIR}/codeckey.txt ..."
    echo_info "Codeckey md5sum: $(md5sum ${DEPLOYMENT_DIR}/${DEPLOYMENT_CODEC_DIR}/codeckey.txt | awk '{print $1}')"
    cp -f ${DEPLOYMENT_DIR}/${DEPLOYMENT_CODEC_DIR}/codeckey.txt ${_dumpdir}/codec
    echo_info "Done."
  fi
  

  do_dump_database_dataset "${_dumpdir}"

  do_dump_es_dataset "${_dumpdir}"
  echo_info "Generating dataset ..."

  local _bakcupExt=""
  if ${DEPLOYMENT_CHAT_ENABLED}; then
    _bakcupExt="${_bakcupExt} chat.dump chat.name"
  fi 
  if ${DEPLOYMENT_KEYCLOAK_ENABLED}; then
    _bakcupExt="${_bakcupExt} keycloak"
  fi 
  if ${DEPLOYMENT_MATRIX_ENABLED}; then
    _bakcupExt="${_bakcupExt} matrix_${INSTANCE_KEY}"
  fi
  _bakcupExt="$(echo ${_bakcupExt} | xargs -r)"
  display_time ${NICE_CMD} tar ${TAR_COMPRESS_PRG} --directory "${_dumpdir}" -cf ${DS_DIR}/${DS_FILENAME}.tar.zst exo search backup.sql codec ${_bakcupExt}
  echo_info "Done."
  echo_info "Dataset ${DS_DIR}/${DS_FILENAME}.tar.zst has been successfuly created!"
  sudo rm -rf "${_dumpdir}"
  if [ ! -z "${DS_TARGET_SERVER:-}" ]; then
    do_transfer_dataset
  fi

}

do_restore_dataset(){
  # System dependent settings
  if ${LINUX}; then
    env_var "TAR_COMPRESS_PRG" "--use-compress-prog=zstd"
    env_var "NICE_CMD" "nice -n 20 ionice -c2 -n7"
  else
    env_var "TAR_COMPRESS_PRG" ""
    env_var "NICE_CMD" "nice -n 20"
  fi

  local _ds_file=""
  if [ -e "${DS_DIR}/${DS_FILENAME}.tar.zst" ]; then
    _ds_file="${DS_DIR}/${DS_FILENAME}.tar.zst"
  elif [ -e "${DS_DIR}/${DS_FILENAME}.tar.bz2" ]; then
    _ds_file="${DS_DIR}/${DS_FILENAME}.tar.bz2"
    env_var "TAR_COMPRESS_PRG" "--use-compress-prog=pbzip2"
  else
    echo_error "Dataset ${DS_DIR}/${DS_FILENAME}.tar.zst (or .tar.bz2) does not exist!"
    exit 1
  fi

  do_drop_data

  mkdir -p ${DEPLOYMENT_DIR}/${DEPLOYMENT_DATA_DIR}/_restore
  echo_info "Loading dataset ..."
  display_time ${NICE_CMD} tar ${TAR_COMPRESS_PRG} --directory ${DEPLOYMENT_DIR}/${DEPLOYMENT_DATA_DIR}/_restore -xf ${_ds_file}
  mv ${DEPLOYMENT_DIR}/${DEPLOYMENT_DATA_DIR}/_restore/exo/* ${DEPLOYMENT_DIR}/${DEPLOYMENT_DATA_DIR}/
  if [ -f ${DEPLOYMENT_DIR}/${DEPLOYMENT_DATA_DIR}/_restore/codec/codeckey.txt ]; then
    echo_info "Restoring codec file ${DEPLOYMENT_DIR}/${DEPLOYMENT_CODEC_DIR}/codeckey.txt ..."
    echo_info "Codeckey md5sum: $(md5sum ${DEPLOYMENT_DIR}/${DEPLOYMENT_DATA_DIR}/_restore/codec/codeckey.txt | awk '{print $1}')"
    mkdir -p ${DEPLOYMENT_DIR}/${DEPLOYMENT_CODEC_DIR}
    mv ${DEPLOYMENT_DIR}/${DEPLOYMENT_DATA_DIR}/_restore/codec/codeckey.txt ${DEPLOYMENT_DIR}/${DEPLOYMENT_CODEC_DIR}
    echo_info "Done."
  fi
  echo_info "Done"

  if ${DEPLOYMENT_CHAT_ENABLED}; then
    do_restore_chat_mongo_dataset
  fi

  if ${DEPLOYMENT_KEYCLOAK_ENABLED}; then
    do_restore_keycloak_dataset
  fi

  do_restore_database_dataset

  do_restore_es_dataset

  if ${DEPLOYMENT_AI_ENABLED}; then
    do_restore_ai_rag_data
  fi

  if ${DEPLOYMENT_MATRIX_ENABLED}; then
    do_restore_matrix_dataset || 
    (do_reset_matrix_plf_database && do_reset_matrix_data) ||
    echo_warn "Failed to restore or reset matrix data"
  fi

  rm -rf ${DEPLOYMENT_DIR}/${DEPLOYMENT_DATA_DIR}/_restore
}

do_init_empty_data(){
  echo_info "Deleting all existing data for ${INSTANCE_DESCRIPTION} ..."
  if ${DEPLOYMENT_DATABASE_ENABLED}; then
    do_drop_database
    do_create_database
  fi

  if ${DEPLOYMENT_JITSI_ENABLED}; then
    do_drop_jitsi_data
    do_create_jitsi
  fi

  if ${DEPLOYMENT_LDAP_ENABLED}; then
    do_drop_ldap_data
    do_create_ldap
  fi
  if ${DEPLOYMENT_IFRAMELY_ENABLED}; then
    do_drop_iframely_data
    do_create_iframely
  fi
  if ${DEPLOYMENT_MATRIX_ENABLED}; then
    do_drop_matrix_data
    do_create_matrix
  fi
  if ${DEPLOYMENT_CLAMAV_ENABLED}; then
    do_drop_clamav_data
    do_create_clamav
  fi
  if ${DEPLOYMENT_AI_ENABLED}; then
    do_drop_ai_data
    do_create_ai
  fi
  do_init_empty_chat_database

  do_drop_es_data
  do_drop_data
  do_drop_mailpit_data
  do_drop_frontail_data
  do_drop_debugproxy_data
  do_drop_keycloak_data
  do_drop_lam_data
  do_drop_caldav_data

  do_create_data
  do_create_es
  do_create_mailpit
  do_create_keycloak
  do_create_caldav
  echo_info "Done"
}

#
# Drops all data used by the instance.
#
do_drop_data() {
  echo_info "Drops instance indexes ..."
  rm -rf ${DEPLOYMENT_DIR}/${DEPLOYMENT_DATA_DIR}/jcr/index/
  echo_info "Done."
  echo_info "Drops instance values ..."
  rm -rf ${DEPLOYMENT_DIR}/${DEPLOYMENT_DATA_DIR}/jcr/values/
  echo_info "Done."
  echo_info "Drops instance codec folder ..."
  rm -rf ${DEPLOYMENT_DIR}/${DEPLOYMENT_CODEC_DIR}/
  echo_info "Done."
  # a generated root password belongs to the dropped data, and the server never writes over an old file
  rm -rf "${DEPLOYMENT_DIR}/${DEPLOYMENT_DATA_DIR}/bootstrap"
}

#
# Function that unpacks the app server archive
#
do_unpack_server() {
  rm -rf ${TMP_DIR}/${INSTANCE_KEY}
  echo_info "Unpacking server ..."
  mkdir -p ${TMP_DIR}/${INSTANCE_KEY}
  set +e
  case ${ARTIFACT_PACKAGING} in
    zip)
      unzip -q ${ARTIFACT_LOCAL_PATH} -d ${TMP_DIR}/${INSTANCE_KEY}
      if [ "$?" -ne "0" ]; then
        # If unpack fails we try to redownload the archive
        echo_warn "unpack of the server failed. We will try to download it a second time."
        rm ${ARTIFACT_LOCAL_PATH}
        do_download_server
        unzip -q ${ARTIFACT_LOCAL_PATH} -d ${TMP_DIR}/${INSTANCE_KEY}
        if [ "$?" -ne "0" ]; then
          echo_error "Unable to unpack the server."
          exit 1
        fi
      fi
    ;;
    tar.gz)
      cd ${TMP_DIR}/${INSTANCE_KEY}
      tar -xzf ${ARTIFACT_LOCAL_PATH}
      if [ "$?" -ne "0" ]; then
        # If unpack fails we try to redownload the archive
        echo_warn "unpack of the server failed. We will try to download it a second time."
        rm ${ARTIFACT_LOCAL_PATH}
        do_download_server
        tar -xzf ${ARTIFACT_LOCAL_PATH}
        if [ "$?" -ne "0" ]; then
          echo_error "Unable to unpack the server."
          exit 1
        fi
      fi
      cd -
    ;;
    *)
      echo_error "Invalid packaging \"${ARTIFACT_PACKAGING}\""
      print_usage
      exit 1
    ;;
  esac
  set -e
  DEPLOYMENT_PID_FILE=${SRV_DIR}/${INSTANCE_KEY}.pid
  mkdir -p ${SRV_DIR}
  echo_info "Deleting existing server ..."
  local _kc_log_dir=$(find ${SRV_DIR}/${INSTANCE_KEY} -maxdepth 4 -name keycloak -type d -path "*/logs/keycloak" 2>/dev/null | head -1)
  if [ -n "${_kc_log_dir}" ] && [ -d "${_kc_log_dir}" ]; then
    ${DOCKER_CMD} run --rm -v ${_kc_log_dir}:/opt/keycloak/data/log alpine \
    sh -c "rm -rf /opt/keycloak/data/log/*"
  fi
  local _kc_theme_dir=$(find ${SRV_DIR}/${INSTANCE_KEY} -maxdepth 4 -name keycloak -type d -path "*/themes/keycloak" 2>/dev/null | head -1)
  if [ -n "${_kc_theme_dir}" ] && [ -d "${_kc_theme_dir}" ]; then
    ${DOCKER_CMD} run --rm -v ${_kc_theme_dir}:/mnt/themes alpine \
    sh -c "rm -rf /mnt/themes/*"
  fi
  rm -rf ${SRV_DIR}/${INSTANCE_KEY}
  echo_info "Done"
  cp -rf ${TMP_DIR}/${INSTANCE_KEY} ${SRV_DIR}/${INSTANCE_KEY}
  rm -rf ${TMP_DIR}/${INSTANCE_KEY}

  # We search the server directory
  pushd `find ${SRV_DIR}/${INSTANCE_KEY} -maxdepth 4 -mindepth 1 -name bin -type d`/.. > /dev/null
  DEPLOYMENT_DIR=`pwd -P`
  popd > /dev/null

  case ${DEPLOYMENT_APPSRV_TYPE} in
    tomcat)
      DEPLOYMENT_LOG_PATH=${DEPLOYMENT_DIR}/logs/${DEPLOYMENT_SERVER_LOG_FILE}
    ;;
    jbosseap)
      DEPLOYMENT_LOG_PATH=${DEPLOYMENT_DIR}/standalone/log/${DEPLOYMENT_SERVER_LOG_FILE}
    ;;
    *)
      echo_error "Invalid application server type \"${DEPLOYMENT_APPSRV_TYPE}\""
      print_usage
      exit 1
    ;;
  esac
  echo_info "Server unpacked"
}

#
# Creates all data directories used by the instance.
#
do_create_data() {
  echo_info "Creates instance indexes directory ..."
  mkdir -p ${DEPLOYMENT_DIR}/gatein/data/jcr/index/
  echo_info "Done."
  echo_info "Creates instance values directory ..."
  mkdir -p ${DEPLOYMENT_DIR}/gatein/data/jcr/values/
  echo_info "Done."
  echo_info "Creates instance codec directory ..."
  mkdir -p ${DEPLOYMENT_DIR}${DEPLOYMENT_CODEC_DIR}
  echo_info "Done."
}

do_configure_apache() {
  echo_info "Configure and update AWStats ..."
  mkdir -p ${AWSTATS_CONF_DIR}
  # Regenerates stats for this Vhosts
  export DOMAIN=${DEPLOYMENT_EXT_HOST}
  evaluate_file_content ${ETC_DIR}/awstats/awstats.conf.j2 ${AWSTATS_CONF_DIR}/awstats.${DEPLOYMENT_EXT_HOST}.conf
  [ -e ${ADT_DATA}/var/log/apache2/${DOMAIN}-access.log ] && do_generate_awstats ${DOMAIN} ${ADT_DEV_MODE}
  unset DOMAIN
  # Regenerates stats for root vhosts
  export DOMAIN=${ACCEPTANCE_HOST}
  evaluate_file_content ${ETC_DIR}/awstats/awstats.conf.j2 ${AWSTATS_CONF_DIR}/awstats.${ACCEPTANCE_HOST}.conf
  [ -e ${ADT_DATA}/var/log/apache2/${DOMAIN}-access.log ] && do_generate_awstats ${DOMAIN} ${ADT_DEV_MODE}
  unset DOMAIN
  echo_info "Done."

  # The alias and the domain are written in the Apache virtual host and in file names
  validate_value DEPLOYMENT_APACHE_VHOST_ALIAS '^[A-Za-z0-9]([A-Za-z0-9.-]{0,251}[A-Za-z0-9])?$' "a host name (letters, digits, '.' and '-')"
  validate_value INSTANCE_DOMAIN               '^[A-Za-z0-9]([A-Za-z0-9.-]{0,251}[A-Za-z0-9])?$' "a domain name (letters, digits, '.' and '-')"

  # Auto extract domain name
  if [ ! -z "${DEPLOYMENT_APACHE_VHOST_ALIAS:-}" ] && [ -z "${INSTANCE_DOMAIN:-}" ]; then
    env_var "INSTANCE_DOMAIN" "$(echo ${DEPLOYMENT_APACHE_VHOST_ALIAS} | cut -d'.' -f2,3)"
  fi
  
  # Selct Certificate according to the domain name
  case ${INSTANCE_DOMAIN:-} in
    exoplatform.org)
      if [ "${DEPLOYMENT_CERTBOT_ENABLED:-false}" = "true" ]; then 
        echo_error "Certbot is not available for exoplatform.org domain name!"
        exit 1
      fi
    ;;
    meeds.io)
      # MEEDSIO_XXXXX vars must be set on Jenkins SLAVE or loaded as global envs
      env_var "INSTANCE_SSL_CERTIFICATE_FILE" "${MEEDSIO_SSL_CERTIFICATE_FILE}"
      env_var "INSTANCE_SSL_CERTIFICATE_KEY_FILE"  "${MEEDSIO_SSL_CERTIFICATE_KEY_FILE}"
    ;;
    *)
      if [ "${DEPLOYMENT_CERTBOT_ENABLED:-false}" = "true" ]; then 
        if [ "${DEPLOYMENT_APACHE_HTTPS_ENABLED:-false}" = "true" ] || [ "${DEPLOYMENT_APACHE_HTTPSONLY_ENABLED:-false}" = "true" ]; then
          do_generate_certbot_certificate
        else 
          echo_error "HTTPS must be enabled when enabling certbot!"
          exit 1
        fi
      else 
        echo_error "${INSTANCE_DOMAIN:-} domain isn't supported!"
        exit 1
      fi
    ;;
  esac

  echo_info "Creating Apache Virtual Host ..."
  mkdir -p ${APACHE_CONF_DIR}

  # The parts the virtual hosts share (also rendered for the front-end by "init")
  for _include in compression tls; do
    evaluate_file_content ${ETC_DIR}/apache2/includes/${_include}.include.j2 ${APACHE_CONF_DIR}/includes/${_include}.include
  done
  # Features (chat, websocket, onlyoffice, keycloak, ...) are enabled/disabled with conditions inside the template
  evaluate_file_content ${ETC_DIR}/apache2/includes/instance.include.j2 ${APACHE_CONF_DIR}/includes/${DEPLOYMENT_EXT_HOST}.include

  if ${DEPLOYMENT_APACHE_HTTPSONLY_ENABLED}; then 
    env_var "DEPLOYMENT_APACHE_HTTPS_ENABLED" true
  fi

  case ${DEPLOYMENT_APACHE_SECURITY} in
    public | private) ;;
    *)
      echo_error "Invalid apache security type \"${DEPLOYMENT_APACHE_SECURITY}\""
      print_usage
      exit 1
    ;;
  esac
  if ${DEPLOYMENT_APACHE_HTTPS_ENABLED}; then
    if [ "${DEPLOYMENT_CERTBOT_ENABLED:-false}" != "true" ] && ! ([ -f "${INSTANCE_SSL_CERTIFICATE_FILE}" ] && [ -f "${INSTANCE_SSL_CERTIFICATE_KEY_FILE}" ]); then
      echo_error "Deploying instance with HTTPS scheme but one of \${INSTANCE_SSL_CERTIFICATE_FILE} (\"${INSTANCE_SSL_CERTIFICATE_FILE}\"),\${INSTANCE_SSL_CERTIFICATE_KEY_FILE} (\"${INSTANCE_SSL_CERTIFICATE_KEY_FILE}\") is invalid"
      print_usage
      exit 1
    fi
    if ${DEPLOYMENT_APACHE_HTTPSONLY_ENABLED}; then
      echo_n_info "Deploying Apache instance configuration for HTTPS only..."
    else
      echo_n_info "Deploying Apache instance configuration for HTTP and HTTPS..."
    fi
  else
    echo_n_info "Deploying Apache instance configuration for HTTP only..."
  fi
  # Security, HTTPS and the rules of each feature are handled with conditions inside the template
  evaluate_file_content ${ETC_DIR}/apache2/sites-available/instance.j2 ${APACHE_CONF_DIR}/sites-available/${DEPLOYMENT_EXT_HOST}
  # holds the LDAP bind password: Apache reads its configuration as root
  chmod 600 ${APACHE_CONF_DIR}/sites-available/${DEPLOYMENT_EXT_HOST}
  echo "OK."
  DEPLOYMENT_LOG_URL=${DEPLOYMENT_URL}/logs/${DEPLOYMENT_SERVER_LOG_FILE}
  echo_info "Done."
  echo_info "Rotate Apache logs ..."

  rm -f ${TMP_DIR}/logrotate-${INSTANCE_KEY}
  evaluate_file_content ${ETC_DIR}/logrotate.d/instance.j2 ${TMP_DIR}/logrotate-${INSTANCE_KEY}
  do_logrotate "${TMP_DIR}/logrotate-${INSTANCE_KEY}" ${ADT_DEV_MODE}
  rm -f ${TMP_DIR}/logrotate-${INSTANCE_KEY}

  rm -f ${TMP_DIR}/logrotate-acceptance
  evaluate_file_content ${ETC_DIR}/logrotate.d/frontend.j2 ${TMP_DIR}/logrotate-acceptance
  do_logrotate "${TMP_DIR}/logrotate-acceptance" ${ADT_DEV_MODE}
  rm -f ${TMP_DIR}/logrotate-acceptance

  do_reload_apache ${ADT_DEV_MODE}

  echo_info "Done."
}

do_create_deployment_descriptor() {
  echo_info "Creating deployment descriptor ..."
  mkdir -p ${ADT_CONF_DIR}
  evaluate_file_content ${ETC_DIR}/adt/config.j2 ${ADT_CONF_DIR}/${INSTANCE_KEY}.${ACCEPTANCE_HOST}
  # The descriptor is sourced by bash at every later list/start/stop/undeploy: keep none that could run something
  # (the quoted values are escaped by the template; this checks them, and the few lines that are not quoted)
  if ! assert_sourceable "${ADT_CONF_DIR}/${INSTANCE_KEY}.${ACCEPTANCE_HOST}"; then
    rm -f "${ADT_CONF_DIR}/${INSTANCE_KEY}.${ACCEPTANCE_HOST}"
    exit 1
  fi
  echo_info "Done."
}

do_load_deployment_descriptor() {
  if [ ! -e "${ADT_CONF_DIR}/${INSTANCE_KEY}.${ACCEPTANCE_HOST}" ]; then
    echo_warn "${PRODUCT_NAME} ${PRODUCT_VERSION} isn't deployed !"
    echo_warn "You need to deploy it first."
    exit 1
  else
    source ${ADT_CONF_DIR}/${INSTANCE_KEY}.${ACCEPTANCE_HOST}
  fi
}

#
# Function that deploys (Download+configure) the app server
#
do_deploy() {
  configurable_env_var "DEPLOYMENT_APACHE_SECURITY" "private"
  configurable_env_var "DEPLOYMENT_APACHE_VHOST_ALIAS" ""
  validate_value DEPLOYMENT_APACHE_VHOST_ALIAS '^[A-Za-z0-9]([A-Za-z0-9.-]{0,251}[A-Za-z0-9])?$' "a host name (letters, digits, '.' and '-')"
  configurable_env_var "DEPLOYMENT_DB_TYPE" "HSQLDB"
  configurable_env_var "DEPLOYMENT_JVM_SIZE_MAX" "2g"
  configurable_env_var "DEPLOYMENT_JVM_SIZE_MIN" "512m"
  configurable_env_var "DEPLOYMENT_JVM_PERMSIZE_MAX" "256m"
  configurable_env_var "DEPLOYMENT_LDAP_URL" ""
  configurable_env_var "DEPLOYMENT_LDAP_ADMIN_DN" ""
  configurable_env_var "DEPLOYMENT_LDAP_ADMIN_PWD" ""
  configurable_env_var "DEPLOYMENT_PORT_PREFIX" "80"
  configurable_env_var "DEPLOYMENT_UMASK_VALUE" "0002"
  configurable_env_var "DEPLOYMENT_SMTP_PORT" "25"  

  # Check DEPLOYMENT_PORT_PREFIX if it is inside the ephermal (client) ports range (specified by net.ipv4.ip_local_port_range)
  if [ -z "$(sysctl net.ipv4.ip_local_port_range)" ]; then 
    echo_warn "net.ipv4.ip_local_port_range isn't specified. See below comments in source code for more info."
    # We need to adjust net.ipv4.ip_local_port_range (with root)
    # $> sysctl -w net.ipv4.ip_local_port_range=min_value max_value
  else
    local _epthermal_ports_min=$(sysctl net.ipv4.ip_local_port_range | awk '{print $3}')
    local _epthermal_ports_max=$(sysctl net.ipv4.ip_local_port_range | awk '{print $4}')
    local _deployment_ports_min="${DEPLOYMENT_PORT_PREFIX}00"
    if [[ "${_deployment_ports_min}" -ge "${_epthermal_ports_min}" && "${_deployment_ports_min}" -lt "${_epthermal_ports_max}" ]]; then 
      echo_warn "Port ${DEPLOYMENT_PORT_PREFIX}XX is inside the server ephermal ports range (${_epthermal_ports_min} - ${_epthermal_ports_max})"
      echo_warn "This increases the risk of deployment failures. DEPLOYMENT_PORT_PREFIX or ip_local_port_range needs to be reviewed!"
    else 
      echo_info "Port ${DEPLOYMENT_PORT_PREFIX}XX is outside the server ephermal ports range (${_epthermal_ports_min} - ${_epthermal_ports_max})."
    fi
  fi

  if ${DEPLOYMENT_CHAT_ENABLED}; then
    if ! ${DEPLOYMENT_CHAT_EMBEDDED}; then 
        if [[ ! "${DEPLOYMENT_ADDONS}" =~ .*exo-chat-client.* ]]; then
          echo_error "Chat server standalone is configured, the exo-chat-client addons must be specified on the addon list."
          exit 1
        fi
    fi
  fi

  if ${DEPLOYMENT_KEYCLOAK_ENABLED}; then
    if [[ ! "${DEPLOYMENT_KEYCLOAK_MODE:-SAML}" =~ ^(SAML|OPENID|SAML,OPENID|OPENID,SAML)$ ]]; then 
        echo_error "Keycloak deployment mode should be SAML, OPENID or SAML,OPENID."
        exit 1
    fi
    if keycloak_mode_has SAML && [[ ! "${DEPLOYMENT_ADDONS}" =~ .*exo-saml.* ]]; then
      echo_error "Keycloak deployment with saml2 mode is enabled, the exo-saml addon must be specified on the addon list."
      exit 1
    fi
    # an instance deployed before these options has none of them: false, true and no address list are the former behaviour
    local _kcLoginPage=${DEPLOYMENT_KEYCLOAK_SAML_LOGIN_PAGE:-false} _kcSessionValve=${DEPLOYMENT_KEYCLOAK_SAML_SESSION_VALVE:-true} _kcEnforcedIps=${DEPLOYMENT_KEYCLOAK_SAML_ENFORCED_IPS:-}
    if [[ ! "${_kcLoginPage}" =~ ^(true|false)$ ]]; then
      echo_error "DEPLOYMENT_KEYCLOAK_SAML_LOGIN_PAGE should be true or false."
      exit 1
    fi
    if [[ ! "${_kcSessionValve}" =~ ^(true|false)$ ]]; then
      echo_error "DEPLOYMENT_KEYCLOAK_SAML_SESSION_VALVE should be true or false."
      exit 1
    fi
    if ${_kcLoginPage} && ! ${DEPLOYMENT_SAML_LOGIN_PAGE_SUPPORTED:-false}; then
      echo_error "DEPLOYMENT_KEYCLOAK_SAML_LOGIN_PAGE needs the platform 7.3 or later (the exo-saml add-on of the older versions has no login page mode)."
      exit 1
    fi
    if ${_kcLoginPage} && ! keycloak_mode_has SAML; then
      echo_error "DEPLOYMENT_KEYCLOAK_SAML_LOGIN_PAGE needs the SAML mode (DEPLOYMENT_KEYCLOAK_MODE)."
      exit 1
    fi
    if keycloak_mode_has SAML && keycloak_mode_has OPENID && ! ${_kcLoginPage}; then
      echo_error "The SAML and OPENID modes together need the login page (DEPLOYMENT_KEYCLOAK_SAML_LOGIN_PAGE=true): without it every visitor is sent to SAML and the OpenID button is never shown."
      exit 1
    fi
    if [ -n "${_kcEnforcedIps}" ]; then
      if ! ${_kcLoginPage}; then
        echo_error "DEPLOYMENT_KEYCLOAK_SAML_ENFORCED_IPS needs DEPLOYMENT_KEYCLOAK_SAML_LOGIN_PAGE=true."
        exit 1
      fi
      # one list, commas only (it ends up in the JVM options): IPv4, IPv6, CIDR blocks and a-b ranges
      if [[ ! "${_kcEnforcedIps}" =~ ^[0-9A-Fa-f:./,-]+$ ]]; then
        echo_error "DEPLOYMENT_KEYCLOAK_SAML_ENFORCED_IPS should be a comma separated list of IP addresses, CIDR blocks or a-b ranges, without spaces."
        exit 1
      fi
    fi
  fi  

  if ${DEPLOYMENT_CONTINUOUS_ENABLED:-false}; then
    if [[ ! "${PRODUCT_VERSION}" =~ .*-(M(BL|LT)|GA)$ ]]; then
      echo_error "Continuous deployment is enabled and product version must ends with -MLT, -MBL or -GA (e.g. 7.2.0-MLT, 7.2.Z-MLT, 7.2.Z-meed-MLT or 7.2.Z-GA)!"
      exit 1
    fi
  fi

  # Generic Ports
  env_var "DEPLOYMENT_HTTP_PORT" "${DEPLOYMENT_PORT_PREFIX}01"
  env_var "DEPLOYMENT_AJP_PORT" "${DEPLOYMENT_PORT_PREFIX}02"

  # JMX ports
  env_var "DEPLOYMENT_RMI_REG_PORT" "${DEPLOYMENT_PORT_PREFIX}03"
  env_var "DEPLOYMENT_RMI_SRV_PORT" "${DEPLOYMENT_PORT_PREFIX}04"

  # JOD ports
  #env_var "DEPLOYMENT_JOD_CONVERTER_PORTS" "${DEPLOYMENT_PORT_PREFIX}05,${DEPLOYMENT_PORT_PREFIX}06,${DEPLOYMENT_PORT_PREFIX}07"
  env_var "DEPLOYMENT_JOD_CONVERTER_PORTS" "${DEPLOYMENT_PORT_PREFIX}05"

  # CRaSH ports
  env_var "DEPLOYMENT_CRASH_TELNET_PORT" "${DEPLOYMENT_PORT_PREFIX}08"
  env_var "DEPLOYMENT_CRASH_SSH_PORT" "${DEPLOYMENT_PORT_PREFIX}09"

  # Elasticsearch (ES) ports
  env_var "DEPLOYMENT_ES_HTTP_PORT" "${DEPLOYMENT_PORT_PREFIX}22"

  # Elasticsearch (ES) old ports for migration
  env_var "DEPLOYMENT_ES_OLD_HTTP_PORT" "${DEPLOYMENT_PORT_PREFIX}21"

  # ONLYOFFICE  port
  env_var "DEPLOYMENT_ONLYOFFICE_HTTP_PORT" "${DEPLOYMENT_PORT_PREFIX}23"

  # LDAP  port
  env_var "DEPLOYMENT_LDAP_PORT" "${DEPLOYMENT_PORT_PREFIX}89"

  # IFRAMELY  port
  env_var "DEPLOYMENT_IFRAMELY_PORT" "${DEPLOYMENT_PORT_PREFIX}76"

  # Mailpit  port
  env_var "DEPLOYMENT_MAILPIT_SMTP_PORT" "${DEPLOYMENT_PORT_PREFIX}95"
  env_var "DEPLOYMENT_MAILPIT_HTTP_PORT" "${DEPLOYMENT_PORT_PREFIX}97"

  # Frontail port
  env_var "DEPLOYMENT_FRONTAIL_HTTP_PORT" "${DEPLOYMENT_PORT_PREFIX}36"

  # Keycloak  port
  env_var "DEPLOYMENT_KEYCLOAK_HTTP_PORT" "${DEPLOYMENT_PORT_PREFIX}98"

  # Cloudbeaver  port
  env_var "DEPLOYMENT_CLOUDBEAVER_HTTP_PORT" "${DEPLOYMENT_PORT_PREFIX}96"

  # LAM port
  env_var "DEPLOYMENT_LAM_HTTP_PORT" "${DEPLOYMENT_PORT_PREFIX}80"

  # Jitsi  port
  env_var "DEPLOYMENT_JITSI_CALL_HTTP_PORT" "${DEPLOYMENT_PORT_PREFIX}81"
  env_var "DEPLOYMENT_JITSI_WEB_HTTP_PORT" "${DEPLOYMENT_PORT_PREFIX}82"
  env_var "DEPLOYMENT_JITSI_WEB_HTTPS_PORT" "${DEPLOYMENT_PORT_PREFIX}83"
  env_var "DEPLOYMENT_JITSI_JVB_PORT" "${DEPLOYMENT_PORT_PREFIX}84"
  env_var "DEPLOYMENT_JITSI_JVB_COLIBRI_PORT" "${DEPLOYMENT_PORT_PREFIX}86"
  env_var "DEPLOYMENT_JITSI_EXCALIDRAW_BACKEND_PORT" "${DEPLOYMENT_PORT_PREFIX}87"

  # Matrix port
  env_var "DEPLOYMENT_MATRIX_HTTP_PORT" "${DEPLOYMENT_PORT_PREFIX}47"
  
  # Clamav port
  env_var "DEPLOYMENT_CLAMAV_PORT" "${DEPLOYMENT_PORT_PREFIX}33"
  
  # AI port
  env_var "DEPLOYMENT_AI_PORT" "${DEPLOYMENT_PORT_PREFIX}34"

  # Remote debug port (JDWP)
  env_var "DEPLOYMENT_DEBUG_PORT" "${DEPLOYMENT_PORT_PREFIX}26"
  # Remote debug WebSocket adapter port (loopback only, reached through Apache)
  env_var "DEPLOYMENT_DEBUG_WS_PORT" "${DEPLOYMENT_PORT_PREFIX}27"
  # JDWP bind address : loopback unless the legacy exposed mode is requested
  if ${DEPLOYMENT_DEBUG_EXPOSE_PORT}; then
    env_var "DEPLOYMENT_DEBUG_BIND_ADDRESS" "*"
  else
    env_var "DEPLOYMENT_DEBUG_BIND_ADDRESS" "127.0.0.1"
  fi

  # CMIS server  port
  env_var "DEPLOYMENT_CMIS_HTTP_PORT" "${DEPLOYMENT_PORT_PREFIX}24"

  # CalDAV server port
  env_var "DEPLOYMENT_CALDAV_HTTP_PORT" "${DEPLOYMENT_PORT_PREFIX}28"

  if [ ${DEPLOYMENT_CHAT_MONGODB_TYPE} == "DOCKER" ]; then
    env_var "DEPLOYMENT_CHAT_MONGODB_PORT" "${DEPLOYMENT_PORT_PREFIX}17"
  fi

  if ! ${DEPLOYMENT_CHAT_EMBEDDED}; then
    configurable_env_var "DEPLOYMENT_CHAT_SERVER_PORT" "${DEPLOYMENT_PORT_PREFIX}25"
  fi

  if ${ADT_DEV_MODE}; then
    env_var "DEPLOYMENT_EXT_HOST" "localhost"
    env_var "DEPLOYMENT_EXT_PORT" "${DEPLOYMENT_HTTP_PORT}"
  else 
    if [ -z "${INSTANCE_TOKEN:-}" ]; then
      env_var "DEPLOYMENT_EXT_HOST" "${INSTANCE_KEY}.${ACCEPTANCE_HOST}"
    else
      if [ -z "${INSTANCE_ID}" ]; then
        env_var "DEPLOYMENT_EXT_HOST" "${PRODUCT_NAME}-${DEPLOYMENT_PORT_PREFIX}.${ACCEPTANCE_HOST}"
      else
        env_var "DEPLOYMENT_EXT_HOST" "${PRODUCT_NAME}-${DEPLOYMENT_PORT_PREFIX}-${INSTANCE_ID}.${ACCEPTANCE_HOST}"
      fi
    fi  
    env_var "DEPLOYMENT_EXT_PORT" "80"
  fi
  DEPLOYMENT_URL_SCHEME="http"
  ${DEPLOYMENT_APACHE_HTTPSONLY_ENABLED} && DEPLOYMENT_URL_SCHEME="https"
     
  if [ -z ${DEPLOYMENT_APACHE_VHOST_ALIAS} ]; then
    env_var "DEPLOYMENT_URL" $(do_build_url "${DEPLOYMENT_URL_SCHEME}" "${DEPLOYMENT_EXT_HOST}" "${DEPLOYMENT_EXT_PORT}" "")
    env_var "DEPLOYMENT_CMIS_HOST" "${DEPLOYMENT_EXT_HOST}"
  else
    env_var "DEPLOYMENT_URL" $(do_build_url "${DEPLOYMENT_URL_SCHEME}" "${DEPLOYMENT_APACHE_VHOST_ALIAS}" "${DEPLOYMENT_EXT_PORT}" "")
    env_var "DEPLOYMENT_CMIS_HOST" "${DEPLOYMENT_APACHE_VHOST_ALIAS}"
  fi
  
  if [ "${DEPLOYMENT_LDAP_ENABLED}" == "true" ]; then
    if [ -z "${USER_DIRECTORY_BASE_DN}" ] || [ -z "${USER_DIRECTORY_ADMIN_DN}" ] || [ -z "${USER_DIRECTORY_ADMIN_PASSWORD}" ]; then
      echo_error "Directory Base DN: ${USER_DIRECTORY_BASE_DN} , ADMIN DN: ${USER_DIRECTORY_ADMIN_PASSWORD} (or/end) password: ${USER_DIRECTORY_ADMIN_PASSWORD} not set"      
      exit 1
    fi 
    DEPLOYMENT_LDAP_LINK="ldap://${DEPLOYMENT_EXT_HOST}:${DEPLOYMENT_LDAP_PORT}"   
  fi

  if [ "${DEPLOYMENT_IFRAMELY_ENABLED}" == "true" ]; then
    DEPLOYMENT_IFRAMELY_LINK="${DEPLOYMENT_URL}/oembed"
  fi

  if ${DEPLOYMENT_CALDAV_ENABLED}; then
    if [[ ! "${DEPLOYMENT_ADDONS}" =~ .*exo-caldav-integration.* ]]; then
      echo_error "CalDAV deployment is enabled, the exo-caldav-integration addon must be specified on the addon list."
      exit 1
    fi
  fi

  if [ ! -z "${DEPLOYMENT_CHAT_INTERMEDIATE_MONGODB_UPGRADE_VERSIONS:-}" ]; then 
    if [[ ! "${DEPLOYMENT_CHAT_INTERMEDIATE_MONGODB_UPGRADE_VERSIONS}" =~  ^([1-9]\.[0-9] ?)+$ ]]; then 
      echo_error "Invalid intermediate mongo upgrade version!. Should contain only a list of major version eg 6.0 6.1 ..."
      exit 1
    fi
    if [ ${DEPLOYMENT_CHAT_MONGODB_TYPE} != "DOCKER" ]; then 
      echo_error "Intermediate Mongo Upgrade is only supported for Docker mongo type!"
      exit 1
    fi
  fi      

  echo_info "Deploying server ${INSTANCE_DESCRIPTION} ..."

  if [ "${DEPLOYMENT_MAILPIT_ENABLED}" == "true" ]; then
    env_var "DEPLOYMENT_SMTP_PORT" "${DEPLOYMENT_MAILPIT_SMTP_PORT}"
    env_var "EXO_EMAIL_SMTP_STARTTLS_ENABLE" true
    env_var "EXO_EMAIL_SMTP_AUTH" true
  fi

  do_download_server
 
  if [ "${DEPLOYMENT_MODE}" == "RESTORE_DATASET" ] && [ ! -e ${DS_DIR}/${DS_FILENAME}.tar.zst ] && [ ! -e ${DS_DIR}/${DS_FILENAME}.tar.bz2 ]; then
     echo_error "Dataset ${DS_DIR}/${DS_FILENAME}.tar.zst (or .tar.bz2) does not exist! Abort!"
     exit 1
  fi
    
  if [ -e "${ADT_CONF_DIR}/${INSTANCE_KEY}.${ACCEPTANCE_HOST}" ]; then
    # Stop the server
    do_stop
  fi
  if [ "${DEPLOYMENT_MODE}" == "KEEP_DATA" ] || [ "${DEPLOYMENT_MODE}" == "DUMP_DATASET" ] ; then
    echo_info "Archiving existing data ${INSTANCE_DESCRIPTION} ..."
    _tmpdir="${TMP_DIR}/archive-data.${INSTANCE_KEY}.${ACCEPTANCE_HOST}"
    mkdir -p "${_tmpdir}"
    echo_info "Using temporary directory ${_tmpdir}"
    if [ ! -e "${ADT_CONF_DIR}/${INSTANCE_KEY}.${ACCEPTANCE_HOST}" ]; then
      echo_warn "This instance wasn't deployed before. Nothing to keep."
      mkdir -p ${_tmpdir}/$(basename ${DEPLOYMENT_DIR}/${DEPLOYMENT_DATA_DIR})
      mkdir -p ${_tmpdir}/$(basename ${DEPLOYMENT_DIR}/${DEPLOYMENT_CODEC_DIR})
      do_create_database
      do_create_chat_database
      do_create_es
      do_create_onlyoffice
      do_create_cmis
      do_create_mailpit
      do_create_keycloak
      do_create_jitsi
      do_create_caldav
    else
      # Use a subshell to not expose settings loaded from the deployment descriptor
      (
      # Hack to keep the previous deployment directory in case of deployment failure
      local BCK_DEPLOYMENT_DIR=${DEPLOYMENT_DIR:-}
      local BCK_DEPLOYMENT_DATA_DIR=${DEPLOYMENT_DATA_DIR:-}
      local BCK_DEPLOYMENT_CODEC_DIR=${DEPLOYMENT_CODEC_DIR:-}
      # The server have been already deployed.
      # We load its settings from the configuration
      do_load_deployment_descriptor
      # if the job was failed during the deployment, we need to use current build variables instead of the broken deployment descriptor's variables
      if [ -z "${DEPLOYMENT_DIR:-}" ] || [ -z "${DEPLOYMENT_DATA_DIR:-}" ] || [ -z "${DEPLOYMENT_CODEC_DIR:-}" ]; then
        echo_warn "The deployment descriptor is invalid, likely due to a previous failed build. We will proceed by using the directory from current build."
        DEPLOYMENT_DIR=${BCK_DEPLOYMENT_DIR}
        DEPLOYMENT_DATA_DIR=${BCK_DEPLOYMENT_DATA_DIR}
        DEPLOYMENT_CODEC_DIR=${BCK_DEPLOYMENT_CODEC_DIR}
      fi
      if [ -d "${DEPLOYMENT_DIR}/${DEPLOYMENT_DATA_DIR}" ] && [ "$(find "${DEPLOYMENT_DIR}/${DEPLOYMENT_DATA_DIR}" -mindepth 1 -print -quit 2>/dev/null)" ]; then
        if [ -d "${_tmpdir}" ] && [ "$(find "${_tmpdir}" -mindepth 1 -print -quit 2>/dev/null)" ]; then
          echo_warn "Previous archive directory ${_tmpdir} exists from a failed deployment. Skipping overwrite to preserve data."
        else
          mkdir -p ${_tmpdir}
          echo_info "Copying data safely to temporary directory..."
          cp -a ${DEPLOYMENT_DIR}/${DEPLOYMENT_DATA_DIR} ${_tmpdir}/
          if [ -d ${DEPLOYMENT_DIR}/${DEPLOYMENT_CODEC_DIR} ]; then
            if [ -f ${DEPLOYMENT_DIR}/${DEPLOYMENT_CODEC_DIR}/codeckey.txt ]; then
              echo_info "Codeckey md5sum: $(md5sum ${DEPLOYMENT_DIR}/${DEPLOYMENT_CODEC_DIR}/codeckey.txt | awk '{print $1}')"
            fi
            cp -a ${DEPLOYMENT_DIR}/${DEPLOYMENT_CODEC_DIR} ${_tmpdir}/
          else
            echo_warn "No codec directory found."
            mkdir -p ${_tmpdir}/$(basename ${DEPLOYMENT_DIR}/${DEPLOYMENT_CODEC_DIR})
          fi
          echo_info "Data archived in ${_tmpdir}. Original data preserved until deployment completes."
        fi
      else
        mkdir -p ${_tmpdir}/$(basename ${DEPLOYMENT_DIR}/${DEPLOYMENT_DATA_DIR})
        mkdir -p ${_tmpdir}/$(basename ${DEPLOYMENT_DIR}/${DEPLOYMENT_CODEC_DIR})
        do_create_database
        do_create_chat_database
        do_create_es
        do_create_onlyoffice
        do_create_cmis
        do_create_mailpit
        do_create_keycloak
        do_create_jitsi
        do_create_caldav
      fi
      )
    fi
    echo_info "Done."
  fi

  do_unpack_server

  # Initialize database before configuratation
  # before with docker the datase must be started before to retreive the port number
  case "${DEPLOYMENT_MODE}" in
    NO_DATA)
      do_init_empty_data
    ;;
    KEEP_DATA)
      echo_info "Restoring previous data ${INSTANCE_DESCRIPTION} ..."
      rm -rf ${DEPLOYMENT_DIR}/${DEPLOYMENT_DATA_DIR}
      mkdir -p $(dirname ${DEPLOYMENT_DIR}/${DEPLOYMENT_DATA_DIR})
      cp -a ${_tmpdir}/$(basename ${DEPLOYMENT_DIR}/${DEPLOYMENT_DATA_DIR}) ${DEPLOYMENT_DIR}/${DEPLOYMENT_DATA_DIR}
      cp -a ${_tmpdir}/$(basename ${DEPLOYMENT_DIR}/${DEPLOYMENT_CODEC_DIR}) ${DEPLOYMENT_DIR}/${DEPLOYMENT_CODEC_DIR}
      echo_info "Done."
    ;;
    RESTORE_DATASET)
      do_restore_dataset
    ;;
    DUMP_DATASET)
      echo_info "Restoring previous data ${INSTANCE_DESCRIPTION} to be prepared for dataset dumping..."
      rm -rf ${DEPLOYMENT_DIR}/${DEPLOYMENT_DATA_DIR}
      mkdir -p $(dirname ${DEPLOYMENT_DIR}/${DEPLOYMENT_DATA_DIR})
      cp -a ${_tmpdir}/$(basename ${DEPLOYMENT_DIR}/${DEPLOYMENT_DATA_DIR}) ${DEPLOYMENT_DIR}/${DEPLOYMENT_DATA_DIR}
      cp -a ${_tmpdir}/$(basename ${DEPLOYMENT_DIR}/${DEPLOYMENT_CODEC_DIR}) ${DEPLOYMENT_DIR}/${DEPLOYMENT_CODEC_DIR}
      echo_info "Done."
      do_dump_dataset
    ;;
    *)
      echo_error "Invalid deployment mode \"${DEPLOYMENT_MODE}\""
      print_usage
      exit 1
    ;;
  esac

  case ${DEPLOYMENT_APPSRV_TYPE} in
    tomcat)
      do_get_tomcat_settings
      do_configure_tomcat_server
    ;;
    jbosseap)
      do_get_jboss_settings
      do_configure_jbosseap_server
    ;;
    *)
      echo_error "Invalid application server type \"${DEPLOYMENT_APPSRV_TYPE}\""
      print_usage
      exit 1
    ;;
  esac
  # Hack 
  do_configure_chat
  do_configure_apache
  do_create_deployment_descriptor
  if [ -n "${_tmpdir:-}" ] && [ -d "${_tmpdir}" ]; then
    echo_info "Cleaning up temporary archive directory ${_tmpdir} ..."
    rm -rf ${_tmpdir}
    echo_info "Done."
  fi
  do_mark_deployed
  echo_info "Server deployed"
}

#
# Function that starts the app server
#
do_start() {
  # Use a subshell to not expose settings loaded from the deployment descriptor
  (
  # The server is supposed to be already deployed.
  # We load its settings from the configuration
  do_load_deployment_descriptor
  echo_info "Starting server ${INSTANCE_DESCRIPTION} ..."
  chmod 755 ${DEPLOYMENT_DIR}/bin/*.sh
  mkdir -p $(dirname ${DEPLOYMENT_LOG_PATH})
  cd `dirname ${DEPLOYMENT_DIR}/${DEPLOYMENT_SERVER_SCRIPT}`

  # We need to backup existing logs if they already exist
  backup_file $(dirname ${DEPLOYMENT_LOG_PATH}) "${DEPLOYMENT_SERVER_LOG_FILE}"

  do_start_onlyoffice
  do_start_ldap
  do_start_iframely
  do_start_mailpit
  do_start_matrix
  do_start_clamav
  do_start_ai
  do_start_frontail
  do_start_debugproxy
  do_start_keycloak
  do_start_jitsi
  do_start_cmis
  do_start_caldav
  do_start_database
  do_start_cloudbeaver
  do_start_lam
  do_start_es
  do_start_chat_server

  if ${DEPLOYMENT_DEBUG_ENABLED:-false} && ${DEPLOYMENT_DEBUG_EXPOSE_PORT}; then
    echo_warn "Debug port ${DEPLOYMENT_DEBUG_PORT} is exposed WITHOUT authentication (DEPLOYMENT_DEBUG_EXPOSE_PORT=true)"
    do_ufw_open_port ${DEPLOYMENT_DEBUG_PORT} "Debug Port" ${ADT_DEV_MODE}
  fi

  if ${DEPLOYMENT_LAM_ENABLED:-false} ; then
    do_ufw_open_port ${DEPLOYMENT_LAM_HTTP_PORT} "LDAP Account Manager HTTP Port" ${ADT_DEV_MODE}
  fi

  if ${DEPLOYMENT_FRONTAIL_ENABLED:-false}; then
    DEPLOYMENT_LIVE_LOG_URL=${DEPLOYMENT_URL}/livelogs
  fi

  # We need this variable for the setenv
  export DEPLOYMENT_CHAT_SERVER_PORT

  # We need this variable for the setenv
  export DEPLOYMENT_ONLYOFFICE_HTTP_PORT
  export DEPLOYMENT_CMIS_HTTP_PORT

  case ${DEPLOYMENT_APPSRV_TYPE} in
    tomcat)
      END_STARTUP_MSG="Server startup in"
      CATALINA_OPTS=""

      if [ ! -f "${DEPLOYMENT_DIR}/bin/setenv-local.sh" ]; then
        export CATALINA_HOME=${DEPLOYMENT_DIR}
        export CATALINA_PID=${DEPLOYMENT_PID_FILE}
        # JVM
        CATALINA_OPTS="${CATALINA_OPTS} -XX:+HeapDumpOnOutOfMemoryError"
        CATALINA_OPTS="${CATALINA_OPTS} -XX:HeapDumpPath="$(dirname ${DEPLOYMENT_LOG_PATH})
        # JMX
        CATALINA_OPTS="${CATALINA_OPTS} -Dcom.sun.management.jmxremote=true"
        CATALINA_OPTS="${CATALINA_OPTS} -Dcom.sun.management.jmxremote.ssl=false"
        CATALINA_OPTS="${CATALINA_OPTS} -Dcom.sun.management.jmxremote.password.file=${DEPLOYMENT_DIR}/conf/jmxremote.password"
        CATALINA_OPTS="${CATALINA_OPTS} -Dcom.sun.management.jmxremote.access.file=${DEPLOYMENT_DIR}/conf/jmxremote.access"
        CATALINA_OPTS="${CATALINA_OPTS} -Djava.rmi.server.hostname=${DEPLOYMENT_EXT_HOST}"
        # Email
        CATALINA_OPTS="${CATALINA_OPTS} -Dgatein.email.domain.url=${DEPLOYMENT_URL}"
        CATALINA_OPTS="${CATALINA_OPTS} -Dgatein.email.smtp.from=noreply+acceptance@exoplatform.com"
        CATALINA_OPTS="${CATALINA_OPTS} -Dgatein.email.smtp.username="
        CATALINA_OPTS="${CATALINA_OPTS} -Dgatein.email.smtp.password="
        CATALINA_OPTS="${CATALINA_OPTS} -Dgatein.email.smtp.host=localhost"
        CATALINA_OPTS="${CATALINA_OPTS} -Dgatein.email.smtp.port=25"
        CATALINA_OPTS="${CATALINA_OPTS} -Dgatein.email.smtp.starttls.enable=false"
        CATALINA_OPTS="${CATALINA_OPTS} -Dgatein.email.smtp.auth=false"
        CATALINA_OPTS="${CATALINA_OPTS} -Dgatein.email.smtp.socketFactory.port="
        CATALINA_OPTS="${CATALINA_OPTS} -Dgatein.email.smtp.socketFactory.class="
        # JOD Server
        CATALINA_OPTS="${CATALINA_OPTS} -Dwcm.jodconverter.portnumbers=${DEPLOYMENT_JOD_CONVERTER_PORTS}"
        # CRaSH
        CATALINA_OPTS="${CATALINA_OPTS} -Dcrash.telnet.port=${DEPLOYMENT_CRASH_TELNET_PORT}"
        CATALINA_OPTS="${CATALINA_OPTS} -Dcrash.ssh.port=${DEPLOYMENT_CRASH_SSH_PORT}"
        # Elasticsearch
        CATALINA_OPTS="${CATALINA_OPTS} -Des.http.port=${DEPLOYMENT_ES_HTTP_PORT}"
        CATALINA_OPTS="${CATALINA_OPTS} -Dexo.es.index.server.url=http://127.0.0.1:${DEPLOYMENT_ES_HTTP_PORT}"
        CATALINA_OPTS="${CATALINA_OPTS} -Dexo.es.search.server.url=http://127.0.0.1:${DEPLOYMENT_ES_HTTP_PORT}"
        CATALINA_OPTS="${CATALINA_OPTS} -Des.path.data==${DEPLOYMENT_DIR}/${DEPLOYMENT_DATA_DIR}"

        export CATALINA_OPTS
        export EXO_PROFILES="${EXO_PROFILES}"
      fi
      # Additional settings
      export CATALINA_OPTS="${CATALINA_OPTS} ${DEPLOYMENT_OPTS}"
      # Startup the server
      ${DEPLOYMENT_DIR}/${DEPLOYMENT_SERVER_SCRIPT} start
    ;;
    jbosseap)
      case ${DEPLOYMENT_APPSRV_VERSION:0:1} in
        6)
          END_STARTUP_MSG="JBAS01587[45]"
        ;;
        7)
          END_STARTUP_MSG="WFLYSRV0025"
        ;;
        *)
          echo_error "Invalid JBoss EAP server version \"${DEPLOYMENT_APPSRV_VERSION}\""
          print_usage
          exit 1
        ;;
      esac
      # Additional settings
      export JAVA_OPTS="${DEPLOYMENT_OPTS}"
      # Startup the server
      ${DEPLOYMENT_DIR}/${DEPLOYMENT_SERVER_SCRIPT}  > /dev/null 2>&1 &
    ;;
    *)
      echo_error "Invalid application server type \"${DEPLOYMENT_APPSRV_TYPE}\""
      print_usage
      exit 1
    ;;
  esac


  # Wait for logs availability
  while [ true ];
  do
    if [ -e "${DEPLOYMENT_LOG_PATH}" ]; then
      break
    fi
    sleep 1
  done
  # Display logs
  tail -f "${DEPLOYMENT_LOG_PATH}" &
  local _tailPID=$!
  # Check for the end of startup
  set +e
  while [ true ];
  do
    if grep -q "${END_STARTUP_MSG}" "${DEPLOYMENT_LOG_PATH}"; then
      kill ${_tailPID}
      wait ${_tailPID} 2> /dev/null
      break
    fi
    sleep 1
  done
  set -e
  cd -
  echo_info "Server started"
  # Only 8.0+ instances are checked
  if [ "${DEPLOYMENT_APPSRV_TYPE}" = "tomcat" ] && [[ "${PRODUCT_VERSION}" =~ ^([89]|[1-9][0-9]+)\. ]]; then
    do_check_health
  fi
  echo_info "URL  : ${DEPLOYMENT_URL}"
  echo_info "Logs : ${DEPLOYMENT_LOG_URL}"
  if ${DEPLOYMENT_FRONTAIL_ENABLED:-false}; then 
    echo_info "Live logs : ${DEPLOYMENT_LIVE_LOG_URL}"
  fi
  echo_info "JMX  :"
  echo_info " - URL              : ${DEPLOYMENT_JMX_URL}"
  echo_info " - Read only access : acceptanceMonitor/${DEPLOYMENT_JMX_READONLY_PASSWORD}"
  echo_info " - Write access     : acceptanceControl/${DEPLOYMENT_JMX_READWRITE_PASSWORD}"
  if ${DEPLOYMENT_MATRIX_ENABLED:-false}; then
    echo_info "Matrix : ${DEPLOYMENT_MATRIX_ADMIN_USERNAME}/${DEPLOYMENT_MATRIX_ADMIN_PASSWORD}"
  fi
  if [ ! -z "${DEPLOYMENT_CALDAV_ENABLED:-}" ] && ${DEPLOYMENT_CALDAV_ENABLED}; then
    echo_info "CalDAV :"
    echo_info " - Admin  : admin/${DEPLOYMENT_CALDAV_ADMIN_PASSWORD}"
    echo_info " - User   : ${DEPLOYMENT_CALDAV_CALENDAR_USERNAME}/${DEPLOYMENT_CALDAV_CALENDAR_PASSWORD}"
  fi
  if [ ! -z "${DEPLOYMENT_LDAP_LINK}" ]; then
    echo_info "LDAP URL  : ${DEPLOYMENT_LDAP_LINK}"
  fi
  if [ ! -z "${DEPLOYMENT_IFRAMELY_LINK}" ]; then
    echo_info "IFRAMELY URL  : ${DEPLOYMENT_IFRAMELY_LINK}"
  fi
  do_display_root_password
  if ${DEPLOYMENT_DEBUG_ENABLED:-false} ; then
    if ${DEPLOYMENT_DEBUG_EXPOSE_PORT}; then
      echo_info "DEBUG : ${DEPLOYMENT_EXT_HOST}:${DEPLOYMENT_DEBUG_PORT} (exposed, no authentication)"
    else
      echo_info "DEBUG : ${DEPLOYMENT_URL}/debug-ws (LDAP authentication)"
      echo_info " - Hint : the debug port is not exposed. Click the debug badge (stethoscope) of this instance on $(do_build_url "${ACCEPTANCE_SCHEME}" "${ACCEPTANCE_HOST}" "${ACCEPTANCE_PORT}" "/") to get the commands to attach your IDE"
      echo_info "          (websocat + adt-debug.sh bridge with your LDAP login, then attach the debugger to localhost:5005)"
    fi
  fi
  if ${DEPLOYMENT_DEV_ENABLED:-false} ; then
    echo_info "DEV Mode is enabled."
  fi
  do_announce_deployed
  )
}

#
# Asks the platform whether it is healthy once Tomcat has started: warns, never fails
#
do_check_health() {
  local _url="http://localhost:${DEPLOYMENT_HTTP_PORT}/healthcheck"
  local _timeout=${DEPLOYMENT_HEALTHCHECK_TIMEOUT:-120}
  local _code
  if ! [[ "${_timeout}" =~ ^(0|[1-9][0-9]{0,5})$ ]]; then
    echo_warn "DEPLOYMENT_HEALTHCHECK_TIMEOUT must be a number of seconds, using 120"
    _timeout=120
  fi
  local _deadline=$((SECONDS + _timeout))
  echo_info "Checking ${_url} ..."
  while true; do
    _code=$(curl --noproxy '*' -s -o /dev/null -w '%{http_code}' --max-time 10 "${_url}") || true
    case "${_code}" in
      200)
        echo_info "Health check OK"
        return 0
        ;;
      404)
        echo_info "No health check endpoint on this version, skipped"
        return 0
        ;;
    esac
    [ ${SECONDS} -ge ${_deadline} ] && break
    sleep 5
  done
  echo_warn "Health check still failing after ${_timeout}s (last HTTP code: ${_code}), check the server logs"
}

#
# Function that stops the app server
#
do_stop() {
  if [ ! -e "${ADT_CONF_DIR}/${INSTANCE_KEY}.${ACCEPTANCE_HOST}" ]; then
    echo_warn "${PRODUCT_NAME} ${PRODUCT_VERSION} isn't deployed !"
    echo_warn "The product cannot be stopped"
    exit 0
  else
    # Use a subshell to not expose settings loaded from the deployment descriptor
    (
    # The server is supposed to be already deployed.
    # We load its settings from the configuration
    do_load_deployment_descriptor
    if [ -n "${DEPLOYMENT_DIR}" ] && [ -e "${DEPLOYMENT_DIR}" ]; then
      echo_info "Stopping server ${INSTANCE_DESCRIPTION} ... "

      if [ -e ${DEPLOYMENT_PID_FILE} ]; then
        # Testing if pid file is valid
        set +e
        ps $(cat ${DEPLOYMENT_PID_FILE}) > /dev/null
        if [ $? -ne 0 ]; then
          echo_warn "PID file detected but process is not running, removing it..."
          rm ${DEPLOYMENT_PID_FILE}
        fi
        set -e
      fi

      case ${DEPLOYMENT_APPSRV_TYPE} in
        tomcat)
          if [ ! -f "${DEPLOYMENT_DIR}/bin/setenv-local.sh" ]; then
            export CATALINA_HOME=${DEPLOYMENT_DIR}
            export CATALINA_PID=${DEPLOYMENT_PID_FILE}
          fi
          if ([ "${ACTION}" = "undeploy" ] || [ "${DEPLOYMENT_MODE}" = "NO_DATA" ] || [ "${DEPLOYMENT_MODE}" = "RESTORE_DATASET" ]) && [ -s "${DEPLOYMENT_PID_FILE}" ] && pgrep -fl catalina | grep -q "$(cat ${DEPLOYMENT_PID_FILE})" 2>/dev/null; then 
            pid="$(cat ${DEPLOYMENT_PID_FILE})"
            kill -9 ${pid}
            rm ${DEPLOYMENT_PID_FILE}
          else  
            ${DEPLOYMENT_DIR}/${DEPLOYMENT_SERVER_SCRIPT} stop 60 -force > /dev/null 2>&1 || true
          fi  
        ;;
        jbosseap)
          case ${DEPLOYMENT_APPSRV_VERSION:0:1} in
            6)
              ${DEPLOYMENT_DIR}/bin/jboss-cli.sh --controller=localhost:${DEPLOYMENT_MGT_NATIVE_PORT} --connect command=:shutdown > /dev/null 2>&1 || true
            ;;
            7)
              ${DEPLOYMENT_DIR}/bin/jboss-cli.sh --controller=localhost:${DEPLOYMENT_MGT_HTTP_PORT} --connect --command=shutdown > /dev/null 2>&1 || true

              if [ ${DEPLOYMENT_APPSRV_VERSION:2:3} -ge 1 ]; then
                echo_warn "Jboss 7.1 or greater detected, ensuring the shutdown was correct (see ACC-97)..."
                if [ -e ${DEPLOYMENT_PID_FILE} ]; then
                  pid="$(cat ${DEPLOYMENT_PID_FILE})"
                  echo_info "The process pid [${pid}] was found in [${DEPLOYMENT_PID_FILE}] file."
                  set +e
                  ps ${pid}  > /dev/null
                  if [ $? -eq 0 ]; then
                    echo_warn "The process [${pid}] is still present, waiting 30s before killing it...."
                    sleep 30
                    # test if the stop was done in the interval
                    ps ${pid} > /dev/null
                    if [ $? -eq 0 ]; then
                      echo_warn "The process [${pid}] is still present :"
                      ps ${pid}
                      echo_warn "... Killing [${pid}] process ..."
                      kill -9 ${pid}
                    else
                      echo_info "The process [${pid}] was gone in the interval"
                    fi
                  fi
                  set -e
                else
                  echo_info "Process not found (DEPLOYMENT_PID_FILE variable not set)."
                fi
              fi
            ;;
            *)
              echo_error "Invalid JBoss EAP server version \"${DEPLOYMENT_APPSRV_VERSION}\""
              print_usage
              exit 1
            ;;
          esac
          echo_n_info "Waiting for shutdown "
          while [ -e ${DEPLOYMENT_PID_FILE} ];
          do
            sleep 5
            echo -n "."
          done
          echo " OK."
        ;;
        *)
          echo_error "Invalid application server type \"${DEPLOYMENT_APPSRV_TYPE}\""
          print_usage
          exit 1
        ;;
      esac
      echo_info "Server stopped."
      do_stop_ldap
      do_stop_iframely
      do_stop_mailpit
      do_stop_matrix
      do_stop_clamav
      do_stop_ai
      do_stop_frontail
      do_stop_debugproxy
      do_stop_lam
      do_stop_keycloak
      do_stop_cloudbeaver
      do_stop_jitsi
      do_stop_onlyoffice
      do_stop_cmis
      do_stop_caldav
      do_stop_database
      do_stop_es
      do_stop_chat_server
    else
      echo_warn "No server directory to stop it"
    fi
    )
  fi
  
  # Stop Jodconverter Process
  set +e
  [ ! -z "${DEPLOYMENT_JOD_CONVERTER_PORTS:-}" ] && lsof -n -i :${DEPLOYMENT_JOD_CONVERTER_PORTS} | grep LISTEN | awk '{print $2}' | xargs --no-run-if-empty kill 
  set -e 
}

#
# Function that undeploys (delete) the app server
#
do_undeploy() {
  if [ ! -e "${ADT_CONF_DIR}/${INSTANCE_KEY}.${ACCEPTANCE_HOST}" ]; then
    echo_warn "${PRODUCT_NAME} ${PRODUCT_VERSION} isn't deployed !"
    echo_warn "The product cannot be undeployed"
    exit 0
  else
    # Use a subshell to not expose settings loaded from the deployment descriptor
    (
    # The server is supposed to be already deployed.
    # We load its settings from the configuration
    do_load_deployment_descriptor
    # Stop the server
    do_stop
    if ${DEPLOYMENT_DATABASE_ENABLED}; then
      do_drop_database
    fi
    do_drop_onlyoffice_data
    do_drop_ldap_data
    do_drop_iframely_data
    do_drop_mailpit_data
    do_drop_matrix_data
    do_drop_clamav_data
    do_drop_ai_data
    do_drop_frontail_data
    do_drop_debugproxy_data
    do_drop_keycloak_data
    do_drop_lam_data
    do_drop_cloudbeaver_data
    do_drop_jitsi_data
    do_drop_cmis_data
    do_drop_caldav_data
    do_drop_chat
    do_drop_es_data
    echo_info "Undeploying server ${PRODUCT_DESCRIPTION} ${PRODUCT_VERSION} ..."
    # Delete Awstat config
    rm -f ${AWSTATS_CONF_DIR}/awstats.${DEPLOYMENT_EXT_HOST}.conf
    # Delete the vhost
    rm -f ${APACHE_CONF_DIR}/includes/${DEPLOYMENT_EXT_HOST}.include
    rm -f ${APACHE_CONF_DIR}/sites-available/${DEPLOYMENT_EXT_HOST}
    # Reload Apache to deactivate the config
    do_reload_apache ${ADT_DEV_MODE}
    # Delete the server
    rm -rf ${SRV_DIR}/${INSTANCE_KEY}
    do_forget_deployed
    # Close firewall ports
    do_ufw_close_port ${DEPLOYMENT_RMI_REG_PORT} "JMX RMI REG" ${ADT_DEV_MODE}
    do_ufw_close_port ${DEPLOYMENT_RMI_SRV_PORT} "JMX RMI SRV" ${ADT_DEV_MODE}
    do_ufw_close_port ${DEPLOYMENT_CRASH_SSH_PORT} "CRaSH SSH" ${ADT_DEV_MODE}
    # Close debug port
    [ ! -z "${DEPLOYMENT_DEBUG_PORT:-}" ] && do_ufw_close_port ${DEPLOYMENT_DEBUG_PORT} "Debug Port" ${ADT_DEV_MODE}
    [ ! -z "${DEPLOYMENT_LAM_HTTP_PORT:-}" ] && do_ufw_close_port ${DEPLOYMENT_LAM_HTTP_PORT} "LDAP Account Manager HTTP Port" ${ADT_DEV_MODE}
    if ${DEPLOYMENT_ONLYOFFICE_DOCUMENTSERVER_ENABLED} ; then
      # close firewall port for Onlyoffice documentserver only if addon was deployed
      do_ufw_close_port ${DEPLOYMENT_ONLYOFFICE_HTTP_PORT} "OnlyOffice Documentserver HTTP" ${ADT_DEV_MODE}
    fi
    if [ "${DEPLOYMENT_LDAP_ENABLED}" == "true" ] && [ "${USER_DIRECTORY}" == "LDAP" ]; then
      # Close firewall port for LDAPS
      do_ufw_close_port ${DEPLOYMENT_LDAP_PORT} "Ldap Port" ${ADT_DEV_MODE}
    fi

    if [ "${DEPLOYMENT_CERTBOT_ENABLED}" == "true" ] && [ "${DEPLOYMENT_CERTBOT_UNDEPLOY_CERT_REMOVAL:-true}" == "true" ]; then 
      do_unregister_certbot_certificate
    fi

    echo_info "Server undeployed"
    # Delete the deployment descriptor
    rm ${ADT_CONF_DIR}/${INSTANCE_KEY}.${ACCEPTANCE_HOST}
    )
  fi
}

#
# Function that lists all deployed servers
#
do_list() {
  if [ "$(${CMD_LS} -A ${ADT_CONF_DIR})" ]; then
    TXT_GREEN=$(tput -Txterm-256color setaf 2)
    TXT_RED=$(tput -Txterm-256color setaf 1)
    TXT_CYAN=$(tput -Txterm-256color setaf 6)
    TXT_YELLOW=$(tput -Txterm-256color setaf 3)
    TXT_RESET=$(tput -Txterm-256color sgr0) # Text reset.
    echo_info "Deployed servers : "
    printf "%-40s %-25s %-10s %-10s %-10s %-10s %-10s %-10s %-10s %-10s %-10s\n" "========================================" "=========================" "==========" "==========" "==========" "==========" "==========" "==========" "==========" "==========" "=========="
    printf "%-40s %-25s %-10s %-10s %-10s %-10s %-10s %-10s %-10s %-10s %-10s\n" "Product" "Version" "Bundle" "Database" "Prefix" "HTTP_P" "AJP_P" "JMX_REG_P" "JMX_SRV_P" "CRASH_SSH" "RUNNING"
    printf "%-40s %-25s %-10s %-10s %-10s %-10s %-10s %-10s %-10s %-10s %-10s\n" "========================================" "=========================" "==========" "==========" "==========" "==========" "==========" "==========" "==========" "==========" "=========="
    for f in ${ADT_CONF_DIR}/*
    do
      # Use a subshell to not expose settings loaded from the deployment descriptor
      (
      source ${f}
      if [ -f ${DEPLOYMENT_PID_FILE} ]; then
        set +e
        kill -0 `cat ${DEPLOYMENT_PID_FILE}` > /dev/null 2>&1
        if [ $? -eq 0 ]; then
          STATUS="${TXT_GREEN}true${TXT_RESET}"
        else
          STATUS="${TXT_RED}false${TXT_RESET}"
        fi
        set -e
      else
        STATUS="${TXT_RED}false${TXT_RESET}"
      fi
      printf "%-40s %-25s %-25s %-10s %-10s %10s %10s %10s %10s %10s %10s %-10s\n" "${PRODUCT_DESCRIPTION}" "${PRODUCT_VERSION}" "${INSTANCE_ID}" "${DEPLOYMENT_APPSRV_TYPE}" "${DEPLOYMENT_DB_TYPE}" "${DEPLOYMENT_PORT_PREFIX}XX" "${DEPLOYMENT_HTTP_PORT}" "${DEPLOYMENT_AJP_PORT}" "${DEPLOYMENT_RMI_REG_PORT}" "${DEPLOYMENT_RMI_SRV_PORT}" "${DEPLOYMENT_CRASH_SSH_PORT}" "$STATUS"
      )
    done
  else
    echo_info "No server deployed."
  fi
}

#
# Function that starts all deployed servers
#
do_start_all() {
  if [ "$(${CMD_LS} -A ${ADT_CONF_DIR})" ]; then
    echo_info "Starting all servers ..."
    for f in ${ADT_CONF_DIR}/*
    do
      # Use a subshell to not expose settings loaded from the deployment descriptor
      (
      source ${f}
      do_start
      )
    done
    echo_info "All servers started"
  else
    echo_info "No server deployed."
  fi
}

#
# Function that restarts all deployed servers
#
do_restart_all() {
  if [ "$(${CMD_LS} -A ${ADT_CONF_DIR})" ]; then
    echo_info "Restarting all servers ..."
    for f in ${ADT_CONF_DIR}/*
    do
      # Use a subshell to not expose settings loaded from the deployment descriptor
      (
      source ${f}
      do_stop
      do_start
      )
    done
    echo_info "All servers restarted"
  else
    echo_info "No server deployed."
  fi
}

#
# Function that stops all deployed servers
#
do_stop_all() {
  if [ "$(${CMD_LS} -A ${ADT_CONF_DIR})" ]; then
    echo_info "Stopping all servers ..."
    for f in ${ADT_CONF_DIR}/*
    do
      # Use a subshell to not expose settings loaded from the deployment descriptor
      (
      source ${f}
      do_stop
      )
    done
    echo_info "All servers stopped"
  else
    echo_info "No server deployed."
  fi
}

#
# Function that undeploys all deployed servers
#
do_undeploy_all() {
  if [ "$(${CMD_LS} -A ${ADT_CONF_DIR})" ]; then
    echo_info "Undeploying all servers ..."
    for f in ${ADT_CONF_DIR}/*
    do
      # Use a subshell to not expose settings loaded from the deployment descriptor
      (
      source ${f}
      do_undeploy
      )
    done
    echo_info "All servers undeployed"
  else
    echo_info "No server deployed."
  fi
}
