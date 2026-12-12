#!/bin/bash -eo pipefail
# shellcheck disable=SC1091

cd "$(dirname "${BASH_SOURCE[0]}")/.."
script="$PWD/src/scripts/tag_promote.sh"
SDK_UTILS_SOURCE_ONLY=1 source "$script"

failures=0

assert_eq() {
  local desc="$1" expected="$2" actual="$3"
  if [ "$expected" != "$actual" ]; then
    echo "FAIL: $desc (expected '$expected', got '$actual')"
    failures=$((failures + 1))
  else
    echo "PASS: $desc"
  fi
}

commit_repo() {
  local dir
  dir="$(mktemp -d)"
  git -C "$dir" init -q
  git -C "$dir" config user.email "test@example.com"
  git -C "$dir" config user.name "Test"
  git -C "$dir" commit -q --allow-empty -F -
  echo "$dir"
}

dir="$(printf 'Promote to: 4.3.17\n' | commit_repo)"
actual="$(cd "$dir" && ParsePromoteVersion)"
assert_eq "simple subject-line promote" "4.3.17" "$actual"
rm -rf "$dir"

dir="$(printf 'Promote to: 4.3.17\n\nHuman-Claude interaction log:\n> Promote to: 4.3.17\n' | commit_repo)"
actual="$(cd "$dir" && ParsePromoteVersion)"
assert_eq "body repeats the promote string (C-1190)" "4.3.17" "$actual"
rm -rf "$dir"

dir="$(printf 'Fix a typo\n' | commit_repo)"
actual="$(cd "$dir" && ParsePromoteVersion)"
assert_eq "non-promote commit yields no version" "" "$actual"
rm -rf "$dir"

# CircleCI runs a step's command as a string, not as a file, so run it that way.
dir="$(printf 'Fix a typo\n' | commit_repo)"
actual="$(cd "$dir" && ON_SKIP=':' ON_TAG=':' bash -eo pipefail -c "$(cat "$script")" 2>&1)"
assert_eq "script body runs when executed as a command string" "No tag needed" "$actual"
rm -rf "$dir"

# The whole step, run as CircleCI runs it, against a bare remote standing in for origin.
# promote PREFIX SUBJECT [reject] -- sets status and tags (the remote's tags).
promote() {
  local prefix="$1" subject="$2" reject="${3:-}" remote clone
  remote="$(mktemp -d)"
  git -C "$remote" init -q --bare
  if [ -n "$reject" ]; then
    printf '#!/bin/sh\nexit 1\n' > "$remote/hooks/pre-receive"
    chmod +x "$remote/hooks/pre-receive"
  fi
  clone="$(printf '%s\n' "$subject" | commit_repo)"
  git -C "$clone" remote add origin "$remote"
  git -C "$clone" config push.default current
  git -C "$clone" config remote.pushDefault origin
  status=0
  (cd "$clone" && TAG_PREFIX="$prefix" ON_SKIP=':' ON_TAG=':' bash -eo pipefail -c "$(cat "$script")") >/dev/null 2>&1 || status=$?
  tags="$(git -C "$remote" tag -l)"
  rm -rf "$remote" "$clone"
}

promote "" 'Promote to: 4.3.17'
assert_eq "no prefix tags the bare version" "0 4.3.17" "$status $tags"

promote v 'Promote to: 4.3.17'
assert_eq "prefix goes on the tag" "0 v4.3.17" "$status $tags"

promote v 'Promote to: v4.3.17'
assert_eq "a version that already has the prefix is not doubled" "0 v4.3.17" "$status $tags"

promote v 'Promote to: 4.3.17' reject
assert_eq "a refused tag push fails the step" "failed, no tag" "$([ "$status" -ne 0 ] && echo failed || echo passed), ${tags:-no tag}"

if [ "$failures" -gt 0 ]; then
  echo "$failures failure(s)"
  exit 1
fi

echo "All tests passed"
