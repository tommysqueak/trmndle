#!/bin/sh
#
##############################################################################
#
# Read-only diagnostics for the onlinescreensaver extension.
#
# Usage: troubleshoot.sh [device|screensaver|refresh|network|trmnl|files|logs|all]
#
##############################################################################

cd "$(dirname "$0")"

if [ -e "config.sh" ]; then
  . ./config.sh
else
  echo "config.sh missing - copy config_example.sh to config.sh" >&2
fi
if [ -e "utils.sh" ]; then
  . ./utils.sh
fi

section() {
  printf '\n=== %s ===\n' "$1"
}

have() {
  type "$1" > /dev/null 2>&1
}

device_section() {
  section "device"
  if have eips; then
    eips -i
  else
    echo "eips not found"
  fi
  if have powerd_test; then
    powerd_test -s | grep "Battery Level"
  else
    echo "powerd_test not found"
  fi
  if have lipc-get-prop; then
    printf 'wifi cmState: %s\n' "$(lipc-get-prop com.lab126.wifid cmState)"
    if is_userstore_available; then
      echo "userstore: available"
    else
      echo "userstore: NOT available (USB mass storage active)"
    fi
  else
    echo "lipc-get-prop not found"
  fi
}

screensaver_section() {
  section "screensaver hack (linkss)"
  if [ -z "${SCREENSAVERFOLDER}" ]; then
    echo "SCREENSAVERFOLDER not set (set it in config.sh)"
    return
  fi
  local hack_folder
  hack_folder="${SCREENSAVERFOLDER%/*}"
  if [ -d "${hack_folder}" ]; then
    printf 'linkss folder:     found (%s)\n' "${hack_folder}"
  else
    printf 'linkss folder:     MISSING - screensaver hack NOT installed (%s)\n' "${hack_folder}"
  fi
  if [ -d "${SCREENSAVERFOLDER}" ]; then
    echo "screensavers dir:  found"
  else
    echo "screensavers dir:  MISSING (created by the hack install)"
  fi
  if [ -d /mnt/us/extensions/linkss ]; then
    echo "KUAL menu:         found"
  else
    echo "KUAL menu:         absent (hack settings not available in KUAL)"
  fi
}

scheduler_section() {
  section "scheduler"
  if ps xa 2> /dev/null | grep -v grep | grep -q "scheduler.sh"; then
    echo "scheduler process: RUNNING"
    ps xa | grep -v grep | grep "scheduler.sh"
    if ps xa 2> /dev/null | grep -v grep | grep -q "lipc-wait-event"; then
      echo "event listener:    RUNNING"
    else
      echo "event listener:    NOT RUNNING (scheduler ends when lipc-wait-event dies)"
    fi
  else
    echo "scheduler process: NOT RUNNING - no updates or RTC wakeups until started"
    echo "  start:           /bin/sh /mnt/us/extensions/onlinescreensaver/bin/scheduler.sh &"
  fi
  if [ -f /etc/upstart/onlinescreensaver.conf ]; then
    echo "upstart conf:      installed"
  else
    echo "upstart conf:      NOT installed (auto-start disabled - run enable.sh)"
  fi
  if have initctl; then
    printf 'upstart job:       %s\n' "$(initctl status onlinescreensaver 2> /dev/null || echo unknown)"
  fi
  if [ -f /tmp/onlinescreensaver_new.log ]; then
    printf 'RAM log:           %s lines\n' "$(wc -l < /tmp/onlinescreensaver_new.log | tr -d ' ')"
    tail -n 3 /tmp/onlinescreensaver_new.log
  else
    echo "RAM log:           absent (no activity since last flush, or LOGGING=0)"
  fi
  if [ -f refresh_rate ]; then
    printf 'refresh_rate file: %s\n' "$(cat refresh_rate)"
    ls -l refresh_rate | awk '{print "  last written:", $6, $7, $8}'
  else
    echo "refresh_rate file: absent (no update has persisted one; 300s fallback applies)"
  fi
}

refresh_section() {
  section "refresh"
  if [ -f refresh_rate ]; then
    printf 'refresh_rate: %s seconds\n' "$(cat refresh_rate)"
  else
    echo "no refresh_rate stored yet (no successful update)"
  fi
  if [ ! -e "scheduler.sh" ]; then
    echo "scheduler.sh not found"
    return
  fi
  if ! have lipc-wait-event; then
    echo "lipc-wait-event not found"
    return
  fi
  # load scheduler.sh without entering its event loop
  local tmpbin
  tmpbin="$(mktemp -d 2> /dev/null)" || tmpbin="/tmp/.debug-shims.$$"
  mkdir -p "${tmpbin}"
  printf '#!/bin/sh\nexit 0\n' > "${tmpbin}/lipc-wait-event"
  chmod +x "${tmpbin}/lipc-wait-event"
  local oldpath="${PATH}"
  PATH="${tmpbin}:${PATH}"
  export PATH
  local next_update
  next_update="$(sh -c '
    . ./scheduler.sh
    get_next_update_seconds
  ')"
  PATH="${oldpath}"
  rm -rf "${tmpbin}"
  printf 'next update in %s seconds\n' "${next_update}"
}

network_section() {
  section "network"
  if have lipc-get-prop; then
    printf 'wifi cmState: %s\n' "$(lipc-get-prop com.lab126.wifid cmState)"
  fi
  if ! have curl; then
    echo "curl not found"
    return
  fi
  [ -n "${TRMNL_BASE_URL}" ] || return
  if curl -fs -m 5 -o /dev/null "${TRMNL_BASE_URL}" 2> /dev/null; then
    echo "reachable:   ${TRMNL_BASE_URL}"
  else
    echo "UNREACHABLE: ${TRMNL_BASE_URL}"
  fi
}

trmnl_section() {
  section "trmnl"
  if [ -z "${TRMNL_BASE_URL}" ] || [ -z "${TRMNL_API_KEY}" ]; then
    echo "TRMNL not configured (set TRMNL_BASE_URL and TRMNL_API_KEY in config.sh)"
    return
  fi
  if [ ! -e "trmnl.sh" ]; then
    echo "trmnl.sh not found"
    return
  fi
  . ./trmnl.sh
  printf 'panel dimensions: %s\n' "$(get_kindle_dimensions)"
  echo "dry run: same read-only API call an update makes (key not printed)"
  local image_url
  image_url="$(get_trmnl_image)"
  if [ -n "${image_url}" ]; then
    printf 'parsed image_url: %s\n' "${image_url}"
  else
    echo "no image_url parsed"
  fi
  if [ -f /tmp/onlinescreensaver_new.log ]; then
    echo "--- recent log lines ---"
    tail -n 5 /tmp/onlinescreensaver_new.log
  fi
}

files_section() {
  section "files"
  if [ -f "config.sh" ]; then
    echo "config:            found"
  else
    echo "config:            MISSING - copy config_example.sh to config.sh"
  fi
  printf 'SCREENSAVERFILE: %s\n' "${SCREENSAVERFILE}"
  if [ -f "${SCREENSAVERFILE}" ]; then
    ls -l "${SCREENSAVERFILE}"
  else
    echo "  missing"
  fi
  printf 'TMPFILE: %s\n' "${TMPFILE}"
  if [ -f "${TMPFILE}" ]; then
    ls -l "${TMPFILE}"
  else
    echo "  absent"
  fi
  if [ -d "${SCREENSAVERFOLDER}" ]; then
    echo "screensaver folder (newest first):"
    ls -lt "${SCREENSAVERFOLDER}" 2> /dev/null | head -n 6
  fi
}

logs_section() {
  section "logs"
  printf 'LOGFILE: %s\n' "${LOGFILE}"
  if [ -f "${LOGFILE}" ]; then
    tail -n 30 "${LOGFILE}"
  else
    echo "  no log file yet"
  fi
  if [ -f /tmp/onlinescreensaver_new.log ]; then
    echo "--- unflushed temp log ($(wc -c < /tmp/onlinescreensaver_new.log | tr -d ' ') bytes, last lines) ---"
    tail -n 10 /tmp/onlinescreensaver_new.log
  fi
}

main() {
  case "${1:-all}" in
    device) device_section ;;
    screensaver) screensaver_section ;;
    scheduler) scheduler_section ;;
    refresh) refresh_section ;;
    network) network_section ;;
    trmnl) trmnl_section ;;
    files) files_section ;;
    logs) logs_section ;;
    all)
      device_section
      screensaver_section
      scheduler_section
      refresh_section
      network_section
      trmnl_section
      files_section
      logs_section
      ;;
    *)
      printf 'usage: %s [device|refresh|network|trmnl|files|logs|all]\n' "$0" >&2
      exit 2
      ;;
  esac
}

main "$@"
