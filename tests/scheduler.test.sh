#!/bin/sh
. "$(dirname "$0")/helpers.sh"
. "$(dirname "$0")/sandbox.sh"

# A: update slower than the old 20s timeout but within the 20s API + 20s
#    download curl budget completes instead of being killed
new_sandbox

set_lipc_output com.lab126.cmd wirelessEnable << 'EOF'
1
EOF
set_lipc_output com.lab126.wifid cmState << 'EOF'
CONNECTED
EOF
set_lipc_output com.lab126.volumd userstoreIsAvailable << 'EOF'
1
EOF
printf '23166\n' > "${SB}/refresh_rate"
cat > "${SB}/update.sh" << EOF
sleep 25
echo done > "${SB}/update_done"
EOF

(cd "${SB}" && sh -c '. ./scheduler.sh; do_update_cycle') > /dev/null 2>&1

assert_file "slow update finished without being killed" "${SB}/update_done"
assert_eq "refresh_rate kept on slow completion" "23166" "$(cat "${SB}/refresh_rate" 2> /dev/null)"
assert_contains "slow update logged as success" "Update completed successfully" "$(cat /tmp/trmndle_new.log 2> /dev/null)"

drop_sandbox
summary
