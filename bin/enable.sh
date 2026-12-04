#!/bin/sh

# change to directory of this script
cd "$(dirname "$0")"

UPSTART_DIR="${UPSTART_DIR:-/etc/upstart}"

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
  exit
fi

if [ ! -d "${UPSTART_DIR}" ]; then
  logger "Upstart folder not found, device too old"
  exit 1
fi

logger "Enabling trmndle auto-update"

mntroot rw
cp trmndle.conf "${UPSTART_DIR}/"
mntroot ro

ps xa 2> /dev/null | grep "[s]cheduler.sh" | awk '{print $1}' | while read -r pid; do
  kill "${pid}" 2> /dev/null
done

initctl reload configuration > /dev/null 2>&1

n=0
until start trmndle > /dev/null 2>&1; do
  n=$((n + 1))
  [ "${n}" -ge 5 ] && break
  sleep 1
done

if initctl status trmndle 2> /dev/null | grep -q running; then
  logger "trmndle job started"
else
  logger "Could not start trmndle job - reboot and try again"
  exit 1
fi
