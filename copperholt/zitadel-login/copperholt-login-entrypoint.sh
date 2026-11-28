#!/bin/sh
# ZITADEL-COOKIE-SECRET01: the Login signs its session cookie and its sign-in proofs with ZITADEL_SESSION_COOKIE_SECRET.
# Upstream reads that only from the environment and, without it, derives the key from the login-client PAT, so
# rotating the PAT signs everyone out. This wrapper reads the value from the mounted Swarm secret file
# (ZITADEL_SESSION_COOKIE_SECRET_FILE, default /run/secrets/zitadel_login_session_cookie_secret) into the variable
# and then runs the image's own entrypoint unchanged ("$@"). The value is never baked into the image, never taken
# from the service definition and never printed.
#
# Fails closed (exit 1, upstream never starts) when the file is missing, unreadable, empty, larger than 4 KiB,
# shorter than 32 characters or not one plain token, and when the variable already arrives set (a value in the
# service definition). Only a local development stack (COPPERHOLT_ENV local or development) may start without the
# file, on upstream's PAT-derived fallback; every other environment, an unset one included, requires it.
set -eu

secret_file="${ZITADEL_SESSION_COOKIE_SECRET_FILE:-/run/secrets/zitadel_login_session_cookie_secret}"
unset ZITADEL_SESSION_COOKIE_SECRET_FILE

refuse() {
  echo "zitadel-login: the session cookie secret $1; not starting" >&2
  exit 1
}

[ "$#" -gt 0 ] || refuse "wrapper was given no command to run"
if [ -n "${ZITADEL_SESSION_COOKIE_SECRET:-}" ]; then
  refuse "must come from its secret file, not from the service environment"
fi
unset ZITADEL_SESSION_COOKIE_SECRET

if [ ! -e "$secret_file" ]; then
  case "${COPPERHOLT_ENV:-}" in
    local|development)
      echo "zitadel-login: no session cookie secret file (local development); upstream derives the key from its PAT" >&2
      exec "$@" ;;
  esac
  refuse "file is missing"
fi
if [ ! -f "$secret_file" ] || [ ! -r "$secret_file" ]; then
  refuse "file is missing or unreadable"
fi
size="$(wc -c <"$secret_file" | tr -d ' ')" || refuse "file is unreadable"
[ "$size" -le 4096 ] || refuse "file is larger than 4 KiB"
secret="$(cat "$secret_file")" || refuse "file is unreadable"
[ -n "$secret" ] || refuse "file is empty"
case "$secret" in
  *[!A-Za-z0-9+/=_-]*) refuse "is not one plain token" ;;
esac
[ "${#secret}" -ge 32 ] || refuse "is shorter than 32 characters"

ZITADEL_SESSION_COOKIE_SECRET="$secret"
export ZITADEL_SESSION_COOKIE_SECRET
unset secret secret_file size
exec "$@"
