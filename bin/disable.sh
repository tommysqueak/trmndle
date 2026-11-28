#!/bin/sh

# change to directory of this script
cd "$(dirname "$0")"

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

logger "Disabling online screensaver auto-update"

stop onlinescreensaver || true

mntroot rw
rm /etc/upstart/onlinescreensaver.conf
mntroot ro
