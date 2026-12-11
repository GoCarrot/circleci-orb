#!/bin/bash
# Uploads PACKAGE to Gemfury; any non-2xx answer fails the step. The push URL carries the
# token, so GEMFURY_PUSH_ENDPOINT comes from the environment, never a command parameter.

: "${PACKAGE:?PACKAGE must be set to the file to upload}"
: "${GEMFURY_PUSH_ENDPOINT:?GEMFURY_PUSH_ENDPOINT must be set}"

# --fail-with-body exits 22 on 4xx and 5xx; the status check catches what it passes, like a
# redirect from a misconfigured endpoint, where nothing was uploaded.
status="$(curl --fail-with-body --show-error -o /dev/stderr -w '%{http_code}' -F "package=@${PACKAGE}" "$GEMFURY_PUSH_ENDPOINT")"
case "$status" in 2??) ;; *) echo "Gemfury answered HTTP ${status}; nothing was uploaded." >&2; exit 1 ;; esac
