#!/bin/sh
. "$(dirname "$0")/helpers.sh"

for tool in zip unzip; do
  if ! command -v "${tool}" > /dev/null 2>&1; then
    fail "required tool available" "${tool}" "(not found)"
    printf '%s: %d passed, %d failed\n' "$0" 0 1
    exit 1
  fi
done

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

new_workdir() {
  WRK="$(mktemp -d "${TMPDIR:-/tmp}/trmndle-release-test.XXXXXX")"
  mkdir "${WRK}/bin" "${WRK}/documents"
  cp "${ROOT}"/bin/*.sh "${ROOT}/bin/trmndle.conf" "${WRK}/bin/"
  printf 'SECRETS' > "${WRK}/bin/config.sh"
  cp "${ROOT}"/documents/*.sh "${WRK}/documents/"
  cp "${ROOT}/config.xml" "${ROOT}/menu.json" "${ROOT}/LICENSE" "${WRK}/"
  cp "${ROOT}/release.sh" "${WRK}/"
}

drop_workdir() {
  [ -n "${WRK}" ] && rm -rf "${WRK}"
}

# A: zip contains the deployment files and excludes local config.sh
new_workdir
out="$(cd "${WRK}" && sh release.sh)"
assert_file "zip created" "${WRK}/trmndle.zip"
assert_contains "zip path printed" "trmndle.zip" "${out}"
listing="$(unzip -l "${WRK}/trmndle.zip")"
assert_contains "bin scripts packaged" "trmndle/bin/update.sh" "${listing}"
assert_contains "upstart conf packaged" "trmndle/bin/trmndle.conf" "${listing}"
assert_contains "config template packaged" "trmndle/bin/config_example.sh" "${listing}"
assert_contains "scriptlet toggle packaged" "trmndle/documents/trmndle-toggle.sh" "${listing}"
assert_contains "scriptlet update packaged" "trmndle/documents/trmndle-update.sh" "${listing}"
assert_contains "kual menu packaged" "trmndle/menu.json" "${listing}"
assert_contains "kual extension packaged" "trmndle/config.xml" "${listing}"
assert_contains "license packaged" "trmndle/LICENSE" "${listing}"
if printf '%s\n' "${listing}" | grep -qF "trmndle/bin/config.sh"; then
  fail "local config.sh excluded" "no bin/config.sh in zip" "bin/config.sh present"
else
  pass
fi
perms="$(unzip -Zl "${WRK}/trmndle.zip" | grep -F 'trmndle/bin/update.sh')"
case "${perms}" in
  -rwx*) pass ;;
  *) fail "scripts stay executable in zip" "-rwx..." "${perms}" ;;
esac

# B: rebuild replaces an existing zip instead of appending to it
(cd "${WRK}" && sh release.sh) > /dev/null 2>&1
copies="$(unzip -l "${WRK}/trmndle.zip" | grep -cF 'trmndle/bin/update.sh')"
assert_eq "rebuild replaces existing zip" "1" "${copies}"
drop_workdir

summary
