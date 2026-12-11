#!/bin/bash
# Uploads a built gem (or any file Gemfury accepts) to Gemfury. Any HTTP error exits non-zero
# (curl exit 22 under --fail-with-body), so the CI step goes red.
#
# Inputs: PACKAGE, the file to upload; GEMFURY_PUSH_ENDPOINT, the push URL, which carries the
# token, so it comes from the environment (a project variable or context) and not from a
# command parameter, where CircleCI would print it.

: "${PACKAGE:?PACKAGE must be set to the file to upload}"
: "${GEMFURY_PUSH_ENDPOINT:?GEMFURY_PUSH_ENDPOINT must be set}"

curl --fail-with-body --show-error -F "package=@${PACKAGE}" "$GEMFURY_PUSH_ENDPOINT"
