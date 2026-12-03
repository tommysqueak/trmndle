#!/bin/sh

folder="${EXTENSIONS_DIR:-/mnt/us/extensions/onlinescreensaver}/"
if [ -d "${folder}" ]; then
  echo "Removing screensaver folder ${folder}"
  rm -rf "${folder}"
else
  echo "Screensaver folder ${folder} does not exist, nothing to remove."
fi

documents="${DOCUMENTS_DIR:-/mnt/us/documents}"
for scriptlet in "${documents}"/online-screensaver-*.sh; do
  [ -e "${scriptlet}" ] || continue
  echo "Removing scriptlet ${scriptlet}"
  rm -f "${scriptlet}"
done
