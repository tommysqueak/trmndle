#!/bin/sh
. "$(dirname "$0")/helpers.sh"
. "$(dirname "$0")/sandbox.sh"

new_sandbox

ext_dir="${SB}/extensions"
docs_dir="${SB}/documents"
mkdir -p "${ext_dir}/onlinescreensaver" "${docs_dir}"
echo payload > "${ext_dir}/onlinescreensaver/config.sh"
for s in enable disable update uninstall; do
  cat > "${docs_dir}/online-screensaver-${s}.sh" << EOF
#!/bin/sh
echo ${s}
EOF
done
echo keep > "${docs_dir}/unrelated.sh"

EXTENSIONS_DIR="${ext_dir}" DOCUMENTS_DIR="${docs_dir}" sh "${SB}/uninstall.sh" > "${SB}/out.txt"

assert_contains "removes payload folder" "Removing screensaver folder" "$(cat "${SB}/out.txt")"
if [ -d "${ext_dir}/onlinescreensaver" ]; then
  fail "removes payload folder" "absent" "present"
else
  pass
fi
for s in enable disable update uninstall; do
  if [ -f "${docs_dir}/online-screensaver-${s}.sh" ]; then
    fail "removes ${s} scriptlet" "absent" "present"
  else
    pass
  fi
done
if [ -f "${docs_dir}/unrelated.sh" ]; then
  pass
else
  fail "keeps unrelated documents" "kept" "removed"
fi

drop_sandbox

new_sandbox
out="$(EXTENSIONS_DIR="${SB}/empty" DOCUMENTS_DIR="${SB}/empty-docs" sh "${SB}/uninstall.sh" 2>&1)"
assert_contains "reports nothing to remove" "nothing to remove" "${out}"

drop_sandbox
summary
