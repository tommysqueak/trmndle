#!/bin/sh
# Name: Online Screensaver: Update now
# Author: trmndle

echo "Updating screensaver from TRMNL..."
if sh /mnt/us/extensions/onlinescreensaver/bin/update.sh; then
  echo "Update finished"
else
  echo "Update failed - check log"
fi
