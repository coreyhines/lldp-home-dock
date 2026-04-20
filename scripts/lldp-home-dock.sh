#!/bin/zsh
set -u

CONFIG_FILE="/usr/local/etc/lldp-home-dock/lldp-home-dock.conf"

if [[ ! -f "${CONFIG_FILE}" ]]; then
  echo "Missing config file: ${CONFIG_FILE}" >&2
  exit 1
fi

# shellcheck disable=SC1090
source "${CONFIG_FILE}"

log() {
  /bin/echo "$(date '+%Y-%m-%d %H:%M:%S') [lldp-home-dock] $*"
}

lldpd_pid_list() {
  local iface="$1"
  ps -axo pid=,command= | awk -v bin="${LLDPD_BIN}" -v iface="${iface}" -v sock="${LLDPD_SOCKET}" '
    $0 ~ bin && $0 ~ " -I " iface "([[:space:]]|$)" && $0 ~ " -u " sock "([[:space:]]|$)" {
      print $1
    }
  '
}

running_pid() {
  local iface="$1"

  if [[ -f "${LLDPD_PIDFILE}" ]]; then
    local pid cmd
    pid="$(<"${LLDPD_PIDFILE}")"
    if [[ -n "${pid}" ]] && kill -0 "${pid}" 2>/dev/null; then
      cmd="$(ps -p "${pid}" -o command= 2>/dev/null || true)"
      if [[ -n "${cmd}" && "${cmd}" == *"${LLDPD_BIN}"* && "${cmd}" == *" -I ${iface}"* && "${cmd}" == *" -u ${LLDPD_SOCKET}"* ]]; then
        /bin/echo "${pid}"
        return 0
      fi
    fi
  fi

  local found
  found="$(lldpd_pid_list "${iface}" | awk 'NR==1{print; exit}')"
  if [[ -n "${found}" ]]; then
    /bin/echo "${found}" > "${LLDPD_PIDFILE}"
    /bin/echo "${found}"
    return 0
  fi

  return 1
}

stop_lldpd() {
  local iface="$1"
  local pids
  pids="$(lldpd_pid_list "${iface}")"
  if [[ -n "${pids}" ]]; then
    /bin/echo "${pids}" | xargs kill 2>/dev/null || true
    sleep 1
    /bin/echo "${pids}" | xargs kill -9 2>/dev/null || true
    rm -f "${LLDPD_PIDFILE}" "${LLDPD_SOCKET}"
    log "Stopped lldpd pids=$(echo "${pids}" | tr '\n' ' ')"
  fi
}

get_iface_mac() {
  local iface="$1"
  ifconfig "${iface}" 2>/dev/null | awk '/ether / {print tolower($2)}'
}

get_iface_ipv4() {
  local iface="$1"
  ifconfig "${iface}" 2>/dev/null | awk '/inet / {print $2; exit}'
}

interface_is_active() {
  local iface="$1"
  ifconfig "${iface}" 2>/dev/null | awk '
    /status: / {
      if ($2 == "active") {
        found=1
      }
    }
    END {
      exit(found ? 0 : 1)
    }
  '
}

gateway_matches() {
  local current_gateway
  current_gateway="$(route -n get default 2>/dev/null | awk '/gateway: / {print $2; exit}')"
  [[ -n "${HOME_GATEWAY}" && "${current_gateway}" == "${HOME_GATEWAY}" ]]
}

home_policy_matches() {
  local iface="$1"
  local iface_mac iface_ip

  iface_mac="$(get_iface_mac "${iface}")"
  iface_ip="$(get_iface_ipv4 "${iface}")"

  [[ -n "${iface_mac}" && "${iface_mac}" == "${DOCK_MAC:l}" ]] || return 1
  [[ -n "${iface_ip}" && "${iface_ip}" == ${HOME_IPV4_PREFIX}* ]] || return 1
  gateway_matches || return 1

  return 0
}

start_lldpd() {
  local iface="$1"
  local pid

  if pid="$(running_pid "${iface}")"; then
    log "lldpd already running pid=${pid}"
    return 0
  fi

  if [[ ! -x "${LLDPD_BIN}" ]]; then
    log "lldpd binary not executable: ${LLDPD_BIN}"
    return 1
  fi

  rm -f "${LLDPD_SOCKET}"

  "${LLDPD_BIN}" -I "${iface}" -u "${LLDPD_SOCKET}"
  sleep 1

  if pid="$(running_pid "${iface}")"; then
    log "Started lldpd on ${iface} pid=${pid}"
    return 0
  fi

  log "Failed to start lldpd on ${iface}"
  return 1
}

main() {
  local iface="${DOCK_INTERFACE}"

  if [[ -z "${iface}" ]]; then
    log "DOCK_INTERFACE is empty; stopping lldpd"
    stop_lldpd "${iface}"
    exit 0
  fi

  if ! interface_is_active "${iface}"; then
    log "Interface ${iface} inactive; stopping lldpd"
    stop_lldpd "${iface}"
    exit 0
  fi

  if home_policy_matches "${iface}"; then
    log "Home dock policy matched on ${iface}; ensure lldpd running"
    start_lldpd "${iface}"
    exit $?
  fi

  log "Home dock policy did not match on ${iface}; stopping lldpd"
  stop_lldpd "${iface}"
}

main "$@"
