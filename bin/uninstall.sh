#!/bin/sh

folder=/mnt/us/extensions/onlinescreensaver/
if [ -d "${folder}" ]; then
  echo "Removing screensaver folder ${folder}"
  rm -rf "${folder}"
else
  echo "Screensaver folder ${folder} does not exist, nothing to remove."
fi
