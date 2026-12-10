#!/bin/sh
# TRMNL API helpers: fetch the screensaver image url and device info.

reset_refresh_rate() {
  echo 300 > "${REFRESH_RATE_FILE}"
}

get_trmnl_image() {
  local missing_settings
  missing_settings=""
  [ -z "${TRMNL_API_KEY}" ] && missing_settings="${missing_settings} TRMNL_API_KEY,"
  [ -z "${TRMNL_BASE_URL}" ] && missing_settings="${missing_settings} TRMNL_BASE_URL,"
  if [ -n "${missing_settings}" ]; then
    logger "Missing${missing_settings%,}. Add to config.sh."
  fi

  local mac_address
  mac_address="$(cat /sys/class/net/wlan0/address | tr a-z A-Z)"

  local battery_percent
  battery_percent="$(get_kindle_battery)"

  # Request the size of the PNG in *pixels* that will martcht the kindles resolution
  local png_dimensions
  png_dimensions="$(get_kindle_dimensions)"
  local png_width="${png_dimensions#* }"
  local png_height="${png_dimensions% *}"

  local trmndle_version
  trmndle_version="$(get_trmndle_version)"

  local trmnl_response
  trmnl_response="$(
    curl -sL -m 20 -w '\n%{http_code}' \
      -H "access-token: ${TRMNL_API_KEY}" \
      -H "percent-charged: ${battery_percent}" \
      -H "png-width: ${png_width}" \
      -H "png-height: ${png_height}" \
      -H "rssi: 0" \
      -H "ID: ${mac_address}" \
      -A "trmnl-kindle/${trmndle_version}" \
      "${TRMNL_BASE_URL}/api/display"
  )"

  local api_code
  api_code="$(printf '%s' "${trmnl_response}" | tail -n 1)"

  local api_body
  api_body="$(printf '%s' "${trmnl_response}" | sed '$d')"

  local image_url

  case "${api_code}" in
    '' | *[!0-9]* | 000)
      logger "Error: No JSON response."
      reset_refresh_rate
      ;;
    *)
      if [ "${api_code}" -ge 400 ] || printf '%s' "${api_body}" | grep -q '"error"'; then
        logger "TRMNL API error (HTTP ${api_code})"
        logger "TRMNL API error body: $(printf '%s' "${api_body}" | cut -c1-120)"
        case "${api_body}" in
          *'"Device not found"'*)
            logger "Device not found - check TRMNL_API_KEY in config.sh"
            ;;
        esac
        reset_refresh_rate
      else
        # Show part of the JSON in debug (trim if it's too long)
        local short_json
        short_json="$(echo "${api_body}" | cut -c1-60)"
        logger "JSON: ${short_json}..."

        # Parse JSON (naive sed approach)
        image_url="$(echo "${api_body}" | sed -n 's/.*"image_url":"\([^"]*\)".*/\1/p' | sed 's/\\u0026/\&/g' | sed 's/\\//g')"

        logger "TRMNL_image_url: ${image_url}"

        local min_refresh_rate=300

        local refresh_rate
        refresh_rate="$(echo "${api_body}" | sed -n 's/.*"refresh_rate":\([^,}]*\).*/\1/p' | tr -d ' "')"
        # API range is 60..86400, so 6+ digits is out of range; rejecting it also stops a bogus
        # value from overflowing the comparison below and parking the wake alarm decades away
        case "${refresh_rate}" in '' | *[!0-9]* | ??????*) refresh_rate=0 ;; esac
        [ "${refresh_rate}" -lt "${min_refresh_rate}" ] && refresh_rate="${min_refresh_rate}"

        # Store for later wake-up scheduling
        echo "${refresh_rate}" > "${REFRESH_RATE_FILE}"
      fi
      ;;
  esac

  echo "${image_url}"
}

get_kindle_dimensions() {
  # fetch info about the kindle
  local result
  result="$(eips -i)"

  # extract resolution dimensions
  local xres
  xres="$(echo "${result}" | grep "xres:" | head -1 | awk '{print $2}')"
  local yres
  yres="$(echo "${result}" | grep "yres:" | head -1 | awk '{print $4}')"

  echo "${xres} ${yres}"
}

get_kindle_battery() {
  local result
  result="$(lipc-get-prop com.lab126.powerd status)"

  # Extract just the percentage
  local battery_level
  battery_level="$(echo "${result}" | grep "Battery Level:" | cut -d ":" -f2 | tr -d '% ')"

  echo "${battery_level}"
}
