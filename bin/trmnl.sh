#!/bin/sh
# TRMNL API helpers: fetch the screensaver image url and device info.

reset_refresh_rate() {
  echo 300 > refresh_rate
}

# The version lives in config.xml, the same source the release workflow reads.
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
  echo "unknown"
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
    curl -sL -m 20 \
      -H "access-token: ${TRMNL_API_KEY}" \
      -H "percent-charged: ${battery_percent}" \
      -H "png-width: ${png_width}" \
      -H "png-height: ${png_height}" \
      -H "rssi: 0" \
      -H "ID: ${mac_address}" \
      -A "trmnl-kindle/${trmndle_version}" \
      "${TRMNL_BASE_URL}/api/display"
  )"

  if [ -z "${trmnl_response}" ]; then
    logger "Error: No JSON response."
    reset_refresh_rate
  else
    # Show part of the JSON in debug (trim if it's too long)
    local short_json
    short_json="$(echo "${trmnl_response}" | cut -c1-60)"
    logger "JSON: ${short_json}..."

    # Parse JSON (naive sed approach)
    local image_url
    image_url="$(echo "${trmnl_response}" | sed -n 's/.*"image_url":"\([^"]*\)".*/\1/p' | sed 's/\\u0026/\&/g' | sed 's/\\//g')"

    logger "TRMNL_image_url: ${image_url}"

    local min_refresh_rate=300

    local refresh_rate
    refresh_rate="$(echo "${trmnl_response}" | sed -n 's/.*"refresh_rate":\([^,}]*\).*/\1/p' | tr -d ' "')"
    # API range is 60..86400, so 6+ digits is out of range; rejecting it also stops a bogus
    # value from overflowing the comparison below and parking the wake alarm decades away
    case "${refresh_rate}" in '' | *[!0-9]* | ??????*) refresh_rate=0 ;; esac
    [ "${refresh_rate}" -lt "${min_refresh_rate}" ] && refresh_rate="${min_refresh_rate}"

    # Store for later wake-up scheduling
    echo "${refresh_rate}" > refresh_rate

  fi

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
