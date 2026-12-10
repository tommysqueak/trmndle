#!/bin/sh
. "$(dirname "$0")/helpers.sh"
. "$(dirname "$0")/sandbox.sh"

API_JSON='{"status":0,"image_url":"http:\/\/image.example\/img.png","filename":"screen-a0f848-1795105057","refresh_rate":900,"reset_firmware":false,"update_firmware":false,"firmware_url":null,"special_function":"sleep","maximum_compatibility":false,"image_url_timeout":30}'
PNG_BODY="$(printf '\211PNGDATA-FOR-TEST')"

run_update() {
  (cd "${SB}" && sh ./update.sh)
}

new_sandbox
printf '%s' "${PNG_BODY}" > "${SB}/image_body"

# A: two-step flow while powerd reports Screen Saver state
set_lipc_output com.lab126.powerd status << 'EOF'
Powerd state: Screen Saver
Remaining time in this state: 63.000000
defer_suspend:0
suspend_grace:0
prevent_screen_saver:0
drive_mode:off
Battery Level: 85%
Last batt event at: 85%
Charging: No
batt_full=0
Battery logging: On
EOF
printf '%s' "${API_JSON}" > "${SB}/response.json"
export STUB_CURL_API_BODY_FILE="${SB}/response.json"
export STUB_CURL_BODY_FILE="${SB}/image_body"

run_update > /dev/null 2>&1

assert_eq "image written to SCREENSAVERFILE" "${PNG_BODY}" "$(cat "${SB}/screensavers/bg_ss00.png")"
if [ -f "${SB}/tmp.png" ]; then fail "temp file removed after success"; else pass; fi
stub_count "trmnl image downloaded" "curl -fsS -m 20 -o ${SB}/tmp.png http://image.example/img.png" 1
stub_called "screen refreshed via eips" "eips -f -g ${SB}/screensavers/bg_ss00.png"
api_line="$(grep -n "curl -sL" "${STUB_LOG}" | head -1 | cut -d: -f1)"
img_line="$(grep -n "curl -fsS" "${STUB_LOG}" | head -1 | cut -d: -f1)"
if [ -n "${api_line}" ] && [ -n "${img_line}" ] && [ "${api_line}" -lt "${img_line}" ]; then pass; else fail "api call precedes image download"; fi
drop_sandbox

# B: image still written when device is active (no screen refresh)
new_sandbox
printf '%s' "${PNG_BODY}" > "${SB}/image_body"
printf '%s' "${API_JSON}" > "${SB}/response.json"
export STUB_CURL_API_BODY_FILE="${SB}/response.json"
export STUB_CURL_BODY_FILE="${SB}/image_body"

run_update > /dev/null 2>&1

assert_eq "image written while active" "${PNG_BODY}" "$(cat "${SB}/screensavers/bg_ss00.png")"
stub_count "no eips refresh while active" "eips -f -g" 0
drop_sandbox

# C: download failure keeps old image, logs via RAM log, resets refresh_rate
new_sandbox
printf 'OLDDATA' > "${SB}/screensavers/bg_ss00.png"
printf '23166\n' > "/tmp/trmndle_refresh_rate"
printf '%s' "${API_JSON}" > "${SB}/response.json"
export STUB_CURL_API_BODY_FILE="${SB}/response.json"
export STUB_CURL_EXIT=4

run_update > /dev/null 2>&1

assert_contains "old image kept on curl failure" "OLDDATA" "$(cat "${SB}/screensavers/bg_ss00.png")"
if [ -f "${SB}/tmp.png" ]; then fail "incomplete temp file cleaned up"; else pass; fi
ram_log="$(cat /tmp/trmndle_new.log 2> /dev/null)"
assert_contains "curl failure logged to RAM log" "curl failed with exit code 4" "${ram_log}"
assert_contains "curl exit code meaning logged to RAM log" "curl error: Unknown exit code 4" "${ram_log}"
if [ -f "${SB}/test.log" ]; then fail "failure written directly to FAT log"; else pass; fi
assert_eq "refresh_rate reset on download failure" "300" "$(cat "/tmp/trmndle_refresh_rate" 2> /dev/null)"
drop_sandbox

# D: empty API response fails the update without attempting a download
new_sandbox
printf 'OLDDATA' > "${SB}/screensavers/bg_ss00.png"
printf '23166\n' > "/tmp/trmndle_refresh_rate"
export STUB_CURL_BODY=""

if run_update > /dev/null 2>&1; then fail "empty api response fails the update"; else pass; fi
assert_contains "old image kept on empty api response" "OLDDATA" "$(cat "${SB}/screensavers/bg_ss00.png")"
stub_count "no download attempted with empty url" "curl -fsS" 0
assert_eq "refresh_rate reset on empty api response" "300" "$(cat "/tmp/trmndle_refresh_rate" 2> /dev/null)"
drop_sandbox

# E: missing config.sh warns but the update still runs
new_sandbox
rm "${SB}/config.sh"
printf '%s' "${API_JSON}" > "${SB}/response.json"
export STUB_CURL_API_BODY_FILE="${SB}/response.json"
export STUB_CURL_BODY_FILE="${SB}/image_body"

err="$(run_update 2>&1 > /dev/null)"

assert_contains "missing config.sh warned" "config.sh missing - copy config_example.sh to config.sh" "${err}"

drop_sandbox

# F: non-PNG body with exit 0 is rejected; old image kept and refresh_rate reset
new_sandbox
printf 'OLDDATA' > "${SB}/screensavers/bg_ss00.png"
printf '23166\n' > "/tmp/trmndle_refresh_rate"
printf '%s' "${API_JSON}" > "${SB}/response.json"
printf '<html>captive portal error page</html>' > "${SB}/image_body"
export STUB_CURL_API_BODY_FILE="${SB}/response.json"
export STUB_CURL_BODY_FILE="${SB}/image_body"

if run_update > /dev/null 2>&1; then fail "non-PNG body fails the update"; else pass; fi
assert_contains "old image kept on non-PNG body" "OLDDATA" "$(cat "${SB}/screensavers/bg_ss00.png")"
if [ -f "${SB}/tmp.png" ]; then fail "temp file cleaned up after non-PNG body"; else pass; fi
assert_eq "refresh_rate reset on non-PNG body" "300" "$(cat "/tmp/trmndle_refresh_rate" 2> /dev/null)"
stub_count "no eips refresh with non-PNG body" "eips -f -g" 0
assert_contains "non-PNG body logged" "not a valid PNG image" "$(cat /tmp/trmndle_new.log 2> /dev/null)"
drop_sandbox

# G: empty body with exit 0 is rejected the same way
new_sandbox
printf 'OLDDATA' > "${SB}/screensavers/bg_ss00.png"
printf '23166\n' > "/tmp/trmndle_refresh_rate"
printf '%s' "${API_JSON}" > "${SB}/response.json"
export STUB_CURL_API_BODY_FILE="${SB}/response.json"
export STUB_CURL_BODY=""

if run_update > /dev/null 2>&1; then fail "empty body fails the update"; else pass; fi
assert_contains "old image kept on empty body" "OLDDATA" "$(cat "${SB}/screensavers/bg_ss00.png")"
assert_eq "refresh_rate reset on empty body" "300" "$(cat "/tmp/trmndle_refresh_rate" 2> /dev/null)"
drop_sandbox

# H: USB mass storage active - update skips without touching FAT or network
new_sandbox
printf 'OLDDATA' > "${SB}/screensavers/bg_ss00.png"
printf '23166\n' > "/tmp/trmndle_refresh_rate"
printf '%s' "${API_JSON}" > "${SB}/response.json"
export STUB_CURL_API_BODY_FILE="${SB}/response.json"
set_lipc_output com.lab126.volumd userstoreIsAvailable << 'EOF'
0
EOF

if run_update > /dev/null 2>&1; then pass; else fail "update skips (exit 0) when userstore unavailable"; fi
assert_contains "old image kept while USB mounted" "OLDDATA" "$(cat "${SB}/screensavers/bg_ss00.png")"
stub_count "no curl calls while USB mounted" "curl" 0
assert_contains "skip reason logged to RAM log" "userstore not available" "$(cat /tmp/trmndle_new.log 2> /dev/null)"
assert_eq "refresh_rate untouched while USB mounted" "23166" "$(cat "/tmp/trmndle_refresh_rate" 2> /dev/null)"
if [ -f "${SB}/test.log" ]; then fail "FAT log touched while USB mounted"; else pass; fi
drop_sandbox

# I: API HTTP 500 with an error json body fails the update, logs the api error
# and resets refresh_rate; no download is attempted
new_sandbox
printf 'OLDDATA' > "${SB}/screensavers/bg_ss00.png"
printf '23166\n' > "/tmp/trmndle_refresh_rate"
cat > "${SB}/response.json" << 'EOF'
{"status":500,"error":"Device not found","reset_firmware":true}
EOF
export STUB_CURL_API_BODY_FILE="${SB}/response.json"
export STUB_CURL_API_HTTP_CODE=500

if run_update > /dev/null 2>&1; then fail "api error fails the update"; else pass; fi
assert_contains "old image kept on api error" "OLDDATA" "$(cat "${SB}/screensavers/bg_ss00.png")"
stub_count "no download attempted on api error" "curl -fsS" 0
assert_contains "api error logged with status code" "TRMNL API error (HTTP 500)" "$(cat /tmp/trmndle_new.log)"
assert_eq "refresh_rate reset on api error" "300" "$(cat "/tmp/trmndle_refresh_rate" 2> /dev/null)"
drop_sandbox

summary
