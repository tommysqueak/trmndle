#!/bin/sh
set -eu

ROOT="$(cd "$(dirname "$0")" && pwd)"
STAGING="$(mktemp -d "${TMPDIR:-/tmp}/trmndle-release.XXXXXX")"
trap 'rm -rf "${STAGING}"' EXIT INT TERM

mkdir "${STAGING}/trmndle" "${STAGING}/trmndle/bin" "${STAGING}/trmndle/documents"
cp "${ROOT}"/bin/*.sh "${ROOT}/bin/trmndle.conf" "${STAGING}/trmndle/bin/"
cp "${ROOT}"/documents/*.sh "${STAGING}/trmndle/documents/"
cp "${ROOT}/config.xml" "${ROOT}/menu.json" "${ROOT}/LICENSE" "${STAGING}/trmndle/"
rm -f "${STAGING}/trmndle/bin/config.sh"

rm -f "${ROOT}/trmndle.zip"
(cd "${STAGING}" && zip -qr "${ROOT}/trmndle.zip" trmndle)
printf '%s\n' "${ROOT}/trmndle.zip"
