#!/bin/sh
. "$(dirname "$0")/helpers.sh"
. "$(dirname "$0")/sandbox.sh"

new_sandbox
rm -f "${SB}/start.calls"
ram_log=/tmp/trmndle_new.log

up_dir="${SB}/upstart"
mkdir -p "${up_dir}"
export UPSTART_DIR="${up_dir}"

decoy_dir="${SB}/decoy"
mkdir -p "${decoy_dir}"
DECOY_MARKER="${SB}/decoy_killed"
export DECOY_MARKER
cat > "${decoy_dir}/scheduler.sh" << 'EOF'
#!/bin/sh
trap 'echo killed >> "$DECOY_MARKER"; exit 0' TERM
while true; do sleep 1; done
EOF
sh "${decoy_dir}/scheduler.sh" &
decoy_pid=$!

FAKE_PS_LINES=" ${decoy_pid} ?  S      0:00 sh ${decoy_dir}/scheduler.sh"
export FAKE_PS_LINES

START_FAILS=2
export START_FAILS
export START_COUNT_FILE="${SB}/start.calls"

got="$(cd "${SB}" && sh enable.sh 2>&1)"

assert_file "installs conf into upstart dir" "${up_dir}/trmndle.conf"

start_calls="$(grep -c '^start trmndle' "${STUB_LOG}")"
assert_eq "retries start until job is registered" "3" "${start_calls:-0}"

stub_count "reloads upstart configuration" "initctl reload-configuration" "1"

n=0
while [ ! -f "${DECOY_MARKER}" ] && [ "${n}" -lt 5 ]; do
  sleep 1
  n=$((n + 1))
done
if [ -f "${DECOY_MARKER}" ]; then
  pass
else
  fail "kills stray scheduler processes"
fi

assert_contains "logs success when job is running" "trmndle job started" "$(cat "${ram_log}" 2> /dev/null)"

kill -9 "${decoy_pid}" 2> /dev/null
wait "${decoy_pid}" 2> /dev/null
drop_sandbox

new_sandbox
ram_log=/tmp/trmndle_new.log
up_dir="${SB}/upstart"
mkdir -p "${up_dir}"
export UPSTART_DIR="${up_dir}"
START_FAILS=99
export START_FAILS
INITCTL_STATE="stop/waiting"
export INITCTL_STATE
START_COUNT_FILE="${SB}/start.calls"

run_out="$(
  cd "${SB}" && sh enable.sh 2>&1
  printf 'rc=%s' "$?"
)"
rc="${run_out##*rc=}"
assert_eq "exits non-zero when job fails to start" "1" "${rc}"
assert_contains "logs job start failure" "Could not start trmndle job - reboot and try again" "$(cat "${ram_log}" 2> /dev/null)"

drop_sandbox

new_sandbox
export UPSTART_DIR="${SB}/missing"
rc="$(
  cd "${SB}" && sh enable.sh > /dev/null 2>&1
  echo "${?}"
)"
assert_eq "exits non-zero when upstart folder is missing" "1" "${rc}"

drop_sandbox
summary
