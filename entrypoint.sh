#!/bin/sh
set -e

# --- Sense-check standard Tailscale environment variables ---------------
# These mirror the variables used by the official tailscale/tailscale image.
# We only warn (never fail the container) so Caddy can still start even if
# Tailscale is left unconfigured.

warn() {
    echo "[entrypoint] WARNING: $1" >&2
}

[ -z "${TS_AUTHKEY:-}" ] && warn "TS_AUTHKEY is not set - node will need to be authenticated manually via 'tailscale up' or the admin console."
[ -z "${TS_HOSTNAME:-}" ] && warn "TS_HOSTNAME is not set - Tailscale will fall back to the container's hostname, which may not be stable."
[ -z "${TS_STATE_DIR:-}" ] && warn "TS_STATE_DIR is not set - node state will not persist across container restarts."
[ -z "${TS_USERSPACE:-}" ] && warn "TS_USERSPACE is not set - defaulting to userspace networking (true), since /dev/net/tun is not usually available in containers."
[ -z "${TS_EXTRA_ARGS:-}" ] && warn "TS_EXTRA_ARGS is not set - no extra flags will be passed to 'tailscale up'."
[ -z "${TS_TAILSCALED_EXTRA_ARGS:-}" ] && warn "TS_TAILSCALED_EXTRA_ARGS is not set - no extra flags will be passed to 'tailscaled'."
[ -z "${TS_ACCEPT_DNS:-}" ] && warn "TS_ACCEPT_DNS is not set - defaulting to Tailscale's own default."

STATE_DIR="${TS_STATE_DIR:-/var/lib/tailscale}"
SOCKET="${TS_SOCKET:-/var/run/tailscale/tailscaled.sock}"
USERSPACE="${TS_USERSPACE:-true}"

mkdir -p "$STATE_DIR" "$(dirname "$SOCKET")"

# --- Start tailscaled -----------------------------------------------------
TAILSCALED_ARGS="--state=${STATE_DIR}/tailscaled.state --socket=${SOCKET}"
if [ "$USERSPACE" = "true" ]; then
    TAILSCALED_ARGS="${TAILSCALED_ARGS} --tun=userspace-networking"
fi

# shellcheck disable=SC2086
tailscaled ${TAILSCALED_ARGS} ${TS_TAILSCALED_EXTRA_ARGS:-} &

# Wait for the daemon socket to appear before calling `tailscale up`.
for i in $(seq 1 30); do
    [ -S "$SOCKET" ] && break
    sleep 0.5
done

TS_UP_ARGS=""
[ -n "${TS_AUTHKEY:-}" ] && TS_UP_ARGS="${TS_UP_ARGS} --auth-key=${TS_AUTHKEY}"
[ -n "${TS_HOSTNAME:-}" ] && TS_UP_ARGS="${TS_UP_ARGS} --hostname=${TS_HOSTNAME}"
[ -n "${TS_ACCEPT_DNS:-}" ] && TS_UP_ARGS="${TS_UP_ARGS} --accept-dns=${TS_ACCEPT_DNS}"
[ -n "${TS_ROUTES:-}" ] && TS_UP_ARGS="${TS_UP_ARGS} --advertise-routes=${TS_ROUTES}"

# Note: --socket is a global flag and must precede the "up" subcommand.
# shellcheck disable=SC2086
tailscale --socket="${SOCKET}" up ${TS_UP_ARGS} ${TS_EXTRA_ARGS:-} || warn "'tailscale up' failed - continuing to start Caddy anyway."

exec "$@"
