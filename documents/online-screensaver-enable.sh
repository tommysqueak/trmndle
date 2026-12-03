#!/bin/sh
# Name: Online Screensaver: Enable auto-download
# Author: trmndle

echo "Enabling auto-download..."
if sh /mnt/us/extensions/onlinescreensaver/bin/enable.sh; then
  echo "Auto-download enabled"
else
  echo "Enable failed - check log"
fi
