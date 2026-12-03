#!/bin/sh
. "$(dirname "$0")/helpers.sh"
. "$(dirname "$0")/sandbox.sh"

run_section() {
  cd "${SB}" && sh troubleshoot.sh screensaver
}

new_sandbox

got="$(run_section)"
assert_contains "reports hack folder found when linkss exists" "linkss folder:     found" "${got}"
assert_contains "reports screensavers dir found when hack installed" "screensavers dir:  found" "${got}"

write_config "SCREENSAVERFOLDER=\"${SB}/elsewhere/screensavers\""
got="$(run_section)"
assert_contains "reports hack not installed when linkss folder missing" "screensaver hack NOT installed" "${got}"
assert_contains "reports screensavers dir missing with hack folder" "screensavers dir:  MISSING" "${got}"

drop_sandbox

new_sandbox
write_config "SCREENSAVERFOLDER="
got="$(run_section)"
assert_contains "reports unset SCREENSAVERFOLDER" "SCREENSAVERFOLDER not set" "${got}"

drop_sandbox
summary
