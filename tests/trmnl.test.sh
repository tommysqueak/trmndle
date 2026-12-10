#!/bin/sh
. "$(dirname "$0")/helpers.sh"
. "$(dirname "$0")/sandbox.sh"

new_sandbox

set_lipc_output com.lab126.powerd status << 'EOF'
Powerd state: Active
Remaining time in this state: 278.028561
defer_suspend:0
suspend_grace:0
prevent_screen_saver:0
drive_mode:off
Battery Level: 7%
Last batt event at: 7%
Charging: No
batt_full=0
Battery logging: On
EOF
# verbatim real API reply
cat > "${SB}/response.json" << 'EOF'
{"status":0,"image_url":"http:\/\/trmnl.local\/storage\/images\/setup-logo.bmp","filename":"screen-a0f848-1795105057","refresh_rate":900,"reset_firmware":false,"update_firmware":false,"firmware_url":null,"special_function":"sleep","maximum_compatibility":false,"image_url_timeout":30}
EOF
export STUB_CURL_API_BODY_FILE="${SB}/response.json"

out="$(cd "${SB}" && . ./config.sh && . ./utils.sh && . ./trmnl.sh && get_trmnl_image)"

assert_eq "parses real api reply image_url" "http://trmnl.local/storage/images/setup-logo.bmp" "${out}"
stub_called "png-width/screen-width is passed to api (landscape swap)" "png-width: 1024"
stub_called "png-height/screen-height is passed to api (landscape swap)" "png-height: 758"
stub_called "battery percent passed to api" "percent-charged: 7"
stub_called "access-token passed to api" "access-token: test-key"
stub_called "Device ID (mac address) passed to api" "ID: AA:BB:CC:DD:EE:FF"
stub_called "User-Agent version comes from config.xml" "trmnl-kindle/9.9"

assert_eq "persists refresh_rate for scheduler" "900" "$(cat "/tmp/trmndle_refresh_rate" 2> /dev/null)"

# variant with query parameters, as sent for signed image urls
cat > "${SB}/response.json" << 'EOF'
{"status":0,"image_url":"https:\/\/images.example\/p.png\u0026v=2","filename":"screen-x","refresh_rate":900,"special_function":"sleep"}
EOF

out="$(cd "${SB}" && . ./config.sh && . ./utils.sh && . ./trmnl.sh && get_trmnl_image)"
assert_eq "unescapes query parameters in image_url" "https://images.example/p.png&v=2" "${out}"

# API may send a rate below the device floor; clamped value must be persisted
cat > "${SB}/response.json" << 'EOF'
{"status":0,"image_url":"https:\/\/images.example\/p.png","filename":"screen-y","refresh_rate":60}
EOF

out="$(cd "${SB}" && . ./config.sh && . ./utils.sh && . ./trmnl.sh && get_trmnl_image)"
assert_eq "persists clamped below-floor refresh_rate" "300" "$(cat "/tmp/trmndle_refresh_rate" 2> /dev/null)"

# a failed fetch must reset refresh_rate so the scheduler retries soon
printf '23166\n' > "/tmp/trmndle_refresh_rate"
export STUB_CURL_API_BODY=""
export STUB_CURL_API_BODY_FILE=""

out="$(cd "${SB}" && . ./config.sh && . ./utils.sh && . ./trmnl.sh && get_trmnl_image)"
assert_eq "empty api response yields no image url" "" "${out}"
assert_eq "empty api response resets refresh_rate" "300" "$(cat "/tmp/trmndle_refresh_rate" 2> /dev/null)"

printf '23166\n' > "/tmp/trmndle_refresh_rate"
export STUB_CURL_API_EXIT=7

out="$(cd "${SB}" && . ./config.sh && . ./utils.sh && . ./trmnl.sh && get_trmnl_image)"
assert_eq "failed api call yields no image url" "" "${out}"
assert_eq "failed api call resets refresh_rate" "300" "$(cat "/tmp/trmndle_refresh_rate" 2> /dev/null)"

# bad api key: TRMNL answers HTTP 500 with an error body instead of image json
printf '23166\n' > "/tmp/trmndle_refresh_rate"
cat > "${SB}/response.json" << 'EOF'
{"status":500,"error":"Device not found","reset_firmware":true}
EOF
export STUB_CURL_API_EXIT=""
export STUB_CURL_API_BODY_FILE="${SB}/response.json"
export STUB_CURL_API_HTTP_CODE=500
ram_log=/tmp/trmndle_new.log

out="$(cd "${SB}" && . ./config.sh && . ./utils.sh && . ./trmnl.sh && get_trmnl_image)"
assert_eq "http 500 error yields no image url" "" "${out}"
assert_eq "http 500 error resets refresh_rate" "300" "$(cat "/tmp/trmndle_refresh_rate" 2> /dev/null)"
assert_contains "http 500 error logged with status code" "TRMNL API error (HTTP 500)" "$(cat "${ram_log}")"
assert_contains "bad api key hint logged" "TRMNL_API_KEY" "$(cat "${ram_log}")"

# some api errors ride on http 200; the error body must still be detected
printf '23166\n' > "/tmp/trmndle_refresh_rate"
export STUB_CURL_API_HTTP_CODE=200

out="$(cd "${SB}" && . ./config.sh && . ./utils.sh && . ./trmnl.sh && get_trmnl_image)"
assert_eq "http 200 error body yields no image url" "" "${out}"
assert_eq "http 200 error body resets refresh_rate" "300" "$(cat "/tmp/trmndle_refresh_rate" 2> /dev/null)"
assert_contains "http 200 error body logged as api error" "TRMNL API error (HTTP 200)" "$(cat "${ram_log}")"

# scriptlet installs ship no config.xml; the UA must still be well-formed
rm -f "${SB}/config.xml"
out="$(cd "${SB}" && . ./config.sh && . ./utils.sh && . ./trmnl.sh && get_trmnl_image)"
stub_called "UA falls back to 0.0.1 without config.xml" "trmnl-kindle/0.0.1"

drop_sandbox
summary
