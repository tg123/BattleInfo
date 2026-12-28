#!/usr/bin/env bash
# Checks the ZIP the packager left in .release: every file listed in the TOC is
# in it, and wowlua-ls finds no errors. Runs in GitHub Actions (lint.yml, bigwig.yml).
set -eo pipefail

shopt -s nullglob
archives=(.release/BattleInfo-*.zip)
if [ "${#archives[@]}" -eq 0 ]; then
  # The packager skips branch pushes whose commit is already tagged.
  # A tag push is a release, so there a missing ZIP is an error.
  if [[ "$GITHUB_EVENT_NAME" == push && "$GITHUB_REF_TYPE" == branch ]]; then
    echo "::notice::No release ZIP produced; skipping wowlua-ls"
    exit 0
  fi
  echo "::error::No release ZIP produced"
  exit 1
fi

extracted="$(mktemp -d "$RUNNER_TEMP/package.XXXXXX")"
unzip -q "${archives[0]}" -d "$extracted"
addon="$extracted/BattleInfo"
toc="$addon/BattleInfo.toc"
if [ ! -f "$toc" ]; then
  echo "::error::Release ZIP is missing BattleInfo/BattleInfo.toc"
  exit 1
fi

failed=0
while IFS= read -r entry || [[ -n "$entry" ]]; do
  entry="${entry#$'\xef\xbb\xbf'}"
  entry="${entry#"${entry%%[![:space:]]*}"}"
  entry="${entry%"${entry##*[![:space:]]}"}"
  [[ -n "$entry" && "$entry" != \#* ]] || continue
  entry="${entry//\\//}"
  if [ ! -f "$addon/$entry" ]; then
    echo "::error::Release ZIP is missing BattleInfo/$entry (listed in BattleInfo.toc)"
    failed=1
  fi
done < "$toc"

binary="$RUNNER_TEMP/wowlua_ls"
curl --fail --silent --show-error --location --retry 3 \
  --output "$binary" \
  https://github.com/TradeSkillMaster/wowlua-ls/releases/download/v1.1.1/wowlua_ls-x86_64-unknown-linux-gnu
echo "791ff790e08c0f873b3686ccfc34b26a1b6f6e9a39ec5898d4e4bd0696080fef  $binary" | sha256sum --check
chmod +x "$binary"

# v1.1.1 exits 1 for warnings too and has no error-only mode, so
# recognize its warning-only summary to keep warnings advisory.
warnings_only='^  [1-9][0-9]* warnings?( \([1-9][0-9]* hints? hidden, use --severity hint\))?$'
log="$RUNNER_TEMP/wowlua-stderr.log"
status=0
"$binary" check "$addon" --severity warning 2>"$log" || status=$?
cat "$log" >&2
if [[ "$status" == 1 && "$(tail -n 1 "$log")" =~ $warnings_only ]]; then
  echo "::notice::wowlua-ls reported advisory warnings"
elif [[ "$status" != 0 ]]; then
  echo "::error::wowlua-ls failed (exit $status)"
  failed=1
fi
exit "$failed"
