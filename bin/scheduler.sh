#!/bin/sh
#
##############################################################################
#
# Battery-efficient TRMNL screensaver scheduler for Kindle
#
# Features:
#   - updates at the refresh_rate returned by the TRMNL API
#   - uses RTC wakeup to minimize battery drain
#   - only stays awake during actual updates
#   - handles screensaver and ready states efficiently
#
##############################################################################

# change to directory of this script
cd "$(dirname "$0")"

# load configuration
if [ -e "config.sh" ]; then
  . ./config.sh
else
  echo "config.sh missing - copy config_example.sh to config.sh" >&2
fi

# load utils
if [ -e "utils.sh" ]; then
  . ./utils.sh
else
  echo "Could not find utils.sh in $(pwd)" >&2
  exit 1
fi

# load trmnl utils
if [ -e "trmnl.sh" ]; then
  . ./trmnl.sh
else
  echo "Could not find trmnl.sh in $(pwd)" >&2
  exit 1
fi

##############################################################################

##############################################################################

get_next_update_seconds() {
  local min_refresh_rate=300
  local refresh_rate
  refresh_rate="$(cat "${REFRESH_RATE_FILE}" 2> /dev/null)"
  case "${refresh_rate}" in '' | *[!0-9]* | ??????*) refresh_rate="" ;; esac
  if [ -z "${refresh_rate}" ] || [ "${refresh_rate}" -lt "${min_refresh_rate}" ]; then
    refresh_rate="${min_refresh_rate}"
  fi
  logger "Next update in ${refresh_rate} seconds (TRMNL refresh_rate)"
  echo "${refresh_rate}"
}

##############################################################################

# perform update with timeout protection (Kindle-compatible)
do_update_cycle() {
  logger "Starting update cycle"

  # Check initial WiFi status and log it
  local wifi_status
  wifi_status="$(lipc-get-prop com.lab126.cmd wirelessEnable)"
  logger "Initial WiFi status: ${wifi_status}"

  # Enable wireless if it is currently off
  if [ 0 -eq "${wifi_status}" ]; then
    logger "WiFi is off, turning it on now"
    lipc-set-prop com.lab126.cmd wirelessEnable 1
  else
    logger "WiFi was already enabled"
  fi

  # Check WiFi connection status
  local wifi_connection
  wifi_connection="$(wait_for_wifi_connection 30)"
  logger "WiFi state after groggy toggle: ${wifi_connection}"

  if [ "${wifi_connection}" != "CONNECTED" ]; then
    logger "WiFi not connected, attempting wireless recovery"
    lipc-set-prop com.lab126.cmd wirelessEnable 0
    sleep 20
    lipc-set-prop com.lab126.cmd wirelessEnable 1
    wifi_connection="$(wait_for_wifi_connection 30)"
    logger "WiFi state after recovery: ${wifi_connection}"
  fi

  if [ "${wifi_connection}" != "CONNECTED" ]; then
    logger "WiFi still not connected, skipping update"
    reset_refresh_rate
    return
  fi

  # Check if userstore is available before attempting update
  if ! is_userstore_available; then
    logger "Skipping update - userstore not available (USB mass storage active)"
    return
  fi

  # Run the update in background
  sh ./update.sh &
  local update_pid=$!

  # Wait for update to complete with timeout
  local timeout=50 # 50 seconds
  local elapsed=0

  while [ "${elapsed}" -lt "${timeout}" ]; do
    if ! kill -0 "${update_pid}" 2> /dev/null; then
      # Process has finished
      wait "${update_pid}"
      local update_result=$?
      if [ "${update_result}" -eq 0 ]; then
        logger "Update completed successfully in ${elapsed} seconds"
      else
        logger "Update failed with exit code ${update_result} after ${elapsed} seconds"
      fi
      return
    fi

    sleep 5
    elapsed=$((elapsed + 5))
  done

  # Timeout reached - kill the update process
  logger "Update timed out after ${timeout} seconds, killing process ${update_pid}"
  reset_refresh_rate
  kill "${update_pid}" 2> /dev/null
  sleep 2
  kill -9 "${update_pid}" 2> /dev/null # Force kill if still running

  logger "Update cycle finished (timed out)"
}

##############################################################################

# Signal handler for clean shutdown
cleanup_and_exit() {
  logger "Received shutdown signal - performing cleanup"
  flush_temp_logs force
  exit 0
}

main() {
  # Set up signal traps for clean shutdown
  trap cleanup_and_exit INT TERM

  # Main event-driven loop
  logger "Starting event-driven scheduler - waiting for powerd events"

  # Flush any leftover temp logs from previous session
  flush_temp_logs force

  lipc-wait-event -m com.lab126.powerd goingToScreenSaver,wakeupFromSuspend,readyToSuspend \
    | while read -r event; do
      logger "Received event: ${event}"

      device_status="$(lipc-get-prop com.lab126.powerd status)"
      logger "Device status: ${device_status}"

      case "${event}" in
        goingToScreenSaver*)
          logger "Going to screensaver - performing scheduled update"
          do_update_cycle
          ;;
        wakeupFromSuspend*)
          logger "Waking from suspend - waiting 2 seconds for system, then updating"
          sleep 2
          do_update_cycle
          ;;
        readyToSuspend*)
          logger "Ready to suspend - setting RTC wakeup timer"
          local next_update_seconds
          next_update_seconds="$(get_next_update_seconds)"
          logger "Next update in ${next_update_seconds} seconds"
          set_rtc_wakeup_relative "${next_update_seconds}"
          ;;
        *)
          logger "Unknown event: ${event}"
          ;;
      esac
    done
}

main "$@"
