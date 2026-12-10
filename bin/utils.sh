#!/bin/sh
##############################################################################
# Essential utility functions for Kindle scheduler
##############################################################################

# Wake scheduling state; kept in RAM so USB mode never writes it to FAT
REFRESH_RATE_FILE="/tmp/trmndle_refresh_rate"

##############################################################################
# Checks if userstore (FAT partition) is safe to write to
# Returns 0 if safe, 1 if not safe (USB mass storage active)

is_userstore_available() {
  local available
  available="$(lipc-get-prop com.lab126.volumd userstoreIsAvailable 2> /dev/null)"
  if [ "${available}" = "1" ]; then
    return 0 # Safe to write
  else
    return 1 # Not safe - USB mass storage active or other issue
  fi
}

##############################################################################
# Flushes temporary logs from RAM to FAT partition when safe
# Only operates when userstore is available
# Optional force parameter bypasses size check

flush_temp_logs() {
  local temp_log="/tmp/trmndle_new.log"
  local force_flush="$1"

  # Skip if logging disabled or no LOGFILE set
  if [ "1" != "${LOGGING}" ] \
    || [ -z "${LOGFILE}" ] \
    || [ "${LOGFILE}" = "stdout" ] \
    || [ "${LOGFILE}" = "/dev/stdout" ]; then
    return
  fi

  # Skip if no temp log exists
  if [ ! -f "${temp_log}" ]; then
    return
  fi

  # Skip if userstore not available
  if ! is_userstore_available; then
    return
  fi

  # Check file size - only flush if >= 32KB or forced
  if [ "${force_flush}" != "force" ]; then
    local log_size
    log_size="$(stat -c%s "${temp_log}" 2> /dev/null || echo "0")"
    if [ "${log_size}" -lt 32768 ]; then
      return # Wait for more logs to accumulate
    fi
  fi

  # Ensure log directory exists
  mkdir -p "$(dirname "${LOGFILE}")" 2> /dev/null

  # Append temp log to main log file and remove temp
  cat "${temp_log}" >> "${LOGFILE}" 2> /dev/null && rm "${temp_log}" 2> /dev/null
}

##############################################################################
# Safe logging function that writes to RAM and conditionally flushes to FAT
# Replaces the original logger() function

logger() {
  local msg="$1"
  local temp_log="/tmp/trmndle_new.log"

  # do nothing if logging is not enabled
  if [ "1" != "${LOGGING}" ]; then
    return
  fi

  # if no logfile is specified, set a default
  if [ -z "${LOGFILE}" ]; then
    LOGFILE=stdout
  fi

  # Handle stdout/stderr directly (no RAM caching needed)
  if [ "${LOGFILE}" = "stdout" ] \
    || [ "${LOGFILE}" = "/dev/stdout" ] \
    || [ "${LOGFILE}" = "/dev/stderr" ]; then
    echo "$(date): ${msg}" >> "${LOGFILE}"
    return
  fi

  # Write to RAM-based temp log
  echo "$(date): ${msg}" >> "${temp_log}"

  # Attempt to flush to FAT if safe and log is large enough (non-blocking)
  flush_temp_logs
}

##############################################################################
# Retrieves the current time in seconds

current_time() {
  date +%s
}

##############################################################################
# Waits until wifid reports a CONNECTED connection manager state
# arguments: $1 - maximum seconds to wait

wait_for_wifi_connection() {
  local timeout="$1"
  local waited=0
  local state
  state="$(lipc-get-prop com.lab126.wifid cmState 2> /dev/null)"
  while [ "${state}" != "CONNECTED" ] && [ "${waited}" -lt "${timeout}" ]; do
    sleep 5
    waited=$((waited + 5))
    state="$(lipc-get-prop com.lab126.wifid cmState 2> /dev/null)"
  done
  echo "${state}"
}

##############################################################################
# Sets RTC wakeup using relative time
# arguments: $1 - time in seconds from now

set_rtc_wakeup_relative() {
  local seconds_from_now="$1"

  # Set new wakeup time (rtcWakeup expects relative seconds)
  lipc-set-prop -i com.lab126.powerd rtcWakeup "${seconds_from_now}"
  local wake_at
  wake_at="$(date -d @$(($(current_time) + seconds_from_now)) +%H:%M:%S)"
  logger "RTC wakeup set for ${seconds_from_now} seconds from now (${wake_at})"
  return 0
}

##############################################################################
# Reads the Trmndle version from config.xml, probing the extension root then
# the working directory. Falls back to 0.0.1 when no manifest exists
# (scriptlet installs)

get_trmndle_version() {
  local config_xml
  for config_xml in ../config.xml config.xml; do
    if [ -e "${config_xml}" ]; then
      local version
      version="$(sed -n 's/.*<version>\(.*\)<\/version>.*/\1/p' "${config_xml}")"
      if [ -n "${version}" ]; then
        echo "${version}"
        return
      fi
    fi
  done
  echo "0.0.1"
}
