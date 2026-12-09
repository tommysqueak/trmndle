#!/bin/sh
#
##############################################################################
#
# Fetch screensaver from a configurable URL.
#
##############################################################################

# change to directory of this script
cd "$(dirname "$0")"

# load configuration
if [ -e "config.sh" ]; then
  . ./config.sh
else
  echo "config.sh missing - copy config_example.sh to config.sh" >&2
  # set default values
  TMPFILE=/tmp/tmp.trmndle.png
fi

# load utils
if [ -e "utils.sh" ]; then
  . ./utils.sh
else
  echo "Could not find utils.sh in $(pwd)" >&2
  exit
fi

# load trmnl utils
if [ -e "trmnl.sh" ]; then
  . ./trmnl.sh
else
  echo "Could not find trmnl.sh in $(pwd)" >&2
  exit
fi

# Check WiFi connection status
wifi_connection="$(lipc-get-prop com.lab126.wifid cmState)"
logger "WiFi connection state: ${wifi_connection}"

# TRMNL roundtrip: call Trmnl -> get image url -> continue as usual with that image url
image_url="$(get_trmnl_image)"

if [ -z "${image_url}" ]; then
  logger "No image url returned from TRMNL"
  reset_refresh_rate
  exit 1
fi

# Capture curl output and exit code for detailed logging
curl_output="$(curl -fsS -m 20 -o "${TMPFILE}" "${image_url}" 2>&1)"
curl_exit_code=$?

if [ "${curl_exit_code}" -eq 0 ]; then
  if [ -s "${TMPFILE}" ] && [ "$(head -c 4 "${TMPFILE}")" = "$(printf '\211PNG')" ]; then
    mv "${TMPFILE}" "${SCREENSAVERFILE}"
    logger "Screen saver image updated successfully from ${image_url}"
    # refresh screen
    if [ "$(lipc-get-prop com.lab126.powerd status | grep "Ready" | wc -l)" -gt 0 ] \
      || [ "$(lipc-get-prop com.lab126.powerd status | grep "Screen Saver" | wc -l)" -gt 0 ]; then
      logger "Updating image on screen"
      eips -f -g "${SCREENSAVERFILE}"
    fi
  else
    fail_msg="downloaded image is not a valid PNG image from ${image_url}"
    logger "${fail_msg}"
    echo "$(date): ${fail_msg}" >> "${LOGFILE}"

    rm -f "${TMPFILE}"
    logger "Removed invalid temporary file ${TMPFILE}"

    reset_refresh_rate
    exit 1
  fi
else
  # Log detailed curl failure information
  fail_msg="curl failed with exit code ${curl_exit_code} when downloading ${image_url}"
  logger "${fail_msg}"
  echo "$(date): ${fail_msg}" >> "${LOGFILE}"

  # Log curl error output if available
  if [ -n "${curl_output}" ]; then
    echo "$(date): curl error output: ${curl_output}" >> "${LOGFILE}"
    logger "curl error: ${curl_output}"
  fi

  # Log common curl exit code meanings
  case "${curl_exit_code}" in
    6) echo "$(date): curl error: Could not resolve host" >> "${LOGFILE}" ;;
    7) echo "$(date): curl error: Could not connect to host" >> "${LOGFILE}" ;;
    22) echo "$(date): curl error: HTTP response >= 400" >> "${LOGFILE}" ;;
    28) echo "$(date): curl error: Operation timed out" >> "${LOGFILE}" ;;
    *) echo "$(date): curl error: Unknown exit code ${curl_exit_code}" >> "${LOGFILE}" ;;
  esac

  # Clean up temp file if it exists but is incomplete
  if [ -f "${TMPFILE}" ]; then
    rm -f "${TMPFILE}"
    logger "Removed incomplete temporary file ${TMPFILE}"
  fi

  reset_refresh_rate
  exit 1
fi
