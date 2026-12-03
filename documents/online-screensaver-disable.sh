#!/bin/sh
# Name: Online Screensaver: Disable auto-download
# Author: trmndle

echo "Disabling auto-download..."
if sh /mnt/us/extensions/onlinescreensaver/bin/disable.sh; then
  echo "Auto-download disabled"
else
  echo "Disable failed - check log"
fi
