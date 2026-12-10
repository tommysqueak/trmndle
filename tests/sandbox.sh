# Per-test sandbox: copy bin/, generate config.sh, put stubs on PATH.
# Source after helpers.sh. Sets SB, STUB_LOG, STUB_LIPC.

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
STUBS="${ROOT}/tests/stubs/bin"

write_config() {
  cat > "${SB}/config.sh" << EOF
SCREENSAVERFOLDER="${SB}/screensavers"
SCREENSAVERFILE="${SB}/screensavers/bg_ss00.png"
LOGGING=1
LOGFILE="${SB}/test.log"
TMPFILE="${SB}/tmp.png"
TRMNL_BASE_URL="http://trmnl.example"
TRMNL_API_KEY="test-key"
$1
EOF
}

new_sandbox() {
  SB="$(mktemp -d "${TMPDIR:-/tmp}/trmndle-test.XXXXXX")"
  cp "$ROOT"/bin/*.sh "${SB}/"
  cp "$ROOT"/bin/trmndle.conf "${SB}/"
  mkdir -p "${SB}/screensavers"
  # fixture manifest with a version unrelated to the repo's, so UA assertions prove derivation
  cat > "${SB}/config.xml" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<extension>
	<information>
		<name>Trmndle</name>
		<version>9.9</version>
		<id>Trmndle</id>
	</information>
</extension>
EOF
  write_config ""
  STUB_LOG="${SB}/stubs.log"
  : > "${STUB_LOG}"
  export STUB_LOG
  export STUB_CURL_BODY=
  export STUB_CURL_BODY_FILE=
  export STUB_CURL_API_BODY=
  export STUB_CURL_API_BODY_FILE=
  export STUB_CURL_EXIT=
  export STUB_CURL_API_EXIT=
  export STUB_CURL_HTTP_CODE=
  export STUB_CURL_API_HTTP_CODE=
  cp -R "$ROOT"/tests/stubs/lipc "${SB}/lipc"
  STUB_LIPC="${SB}/lipc"
  export STUB_LIPC
  rm -f /tmp/trmndle_new.log /tmp/trmndle_refresh_rate
  PATH="${STUBS}:${PATH}"
  export PATH
}

drop_sandbox() {
  [ -n "${SB}" ] && rm -rf "${SB}"
}

set_lipc_output() {
  cat > "${STUB_LIPC}/$1__$2"
}
