#!/bin/sh
. "$(dirname "$0")/helpers.sh"
. "$(dirname "$0")/sandbox.sh"

API_JSON='{"status":0,"image_url":"http:\/\/image.example\/img.png","filename":"screen-a0f848-1795105057","refresh_rate":900,"reset_firmware":false,"update_firmware":false,"firmware_url":null,"special_function":"sleep","maximum_compatibility":false,"image_url_timeout":30}'
PNG_BODY="$(printf '\211PNGDATA-FOR-TEST')"

new_sandbox

# wifid still reports PENDING on the first cmState read after a cold wake
cat > "${SB}/lipc/com.lab126.wifid__cmState" << 'EOF'
#!/bin/sh
dir="$(dirname "$0")"
reads="$(cat "${dir}/cmstate.reads" 2> /dev/null)"
reads=$(( ${reads:-0} + 1 ))
echo "${reads}" > "${dir}/cmstate.reads"
if [ "${reads}" -ge 2 ]; then
  echo CONNECTED
else
  echo PENDING
fi
EOF
chmod +x "${SB}/lipc/com.lab126.wifid__cmState"

set_lipc_output com.lab126.cmd wirelessEnable << 'EOF'
0
EOF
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
printf '%s' "${PNG_BODY}" > "${SB}/image_body"
export STUB_CURL_API_BODY_FILE="${SB}/response.json"
export STUB_CURL_BODY_FILE="${SB}/image_body"

(cd "${SB}" && . ./config.sh && . ./utils.sh && . ./scheduler.sh && do_update_cycle) > /dev/null 2>&1

stub_count "enables wireless" "lipc-set-prop com.lab126.cmd wirelessEnable 1" 1
stub_count "polls cmState until connected" "lipc-get-prop com.lab126.wifid cmState" 3
assert_eq "screensaver updated after wifi connect" "${PNG_BODY}" "$(cat "${SB}/screensavers/bg_ss00.png" 2> /dev/null)"

drop_sandbox
summary
