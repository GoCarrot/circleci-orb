#!/bin/bash -eo pipefail

ParsePromoteVersion() {
  git log -1 --pretty=%s | perl -wne '/[Pp]romote( to)?: ([\w\.\-]+)/i and print $2'
}

Main() {
  git config user.email "team@teak.io"
  git config user.name "Teak CI"

  PVERSION="$(ParsePromoteVersion)"

  if [ -n "$PVERSION" ]; then
    # Stripped first, so "Promote to: v1.2.3" with prefix "v" doesn't tag vv1.2.3.
    git tag -a "${TAG_PREFIX}${PVERSION#"$TAG_PREFIX"}" -m "Promoted by CI"
    git push --tags
    eval "$ON_TAG"
  else
    echo "No tag needed"
    eval "$ON_SKIP"
  fi
}

if [[ -z "${SDK_UTILS_SOURCE_ONLY:-}" ]]; then
  Main
fi
