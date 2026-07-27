# caddy-customs

This a place to keep my Caddy custom images - docker files and such - which get pushed to packages.neillans.co.uk

## Images

### Dockerfile.geoip2

Builds Caddy with the [geoip2](https://github.com/zhangjiayin/caddy-geoip2), [Cloudflare trusted proxy](https://github.com/WeidiDeng/caddy-cloudflare-ip) and [Cloudflare DNS](https://github.com/caddy-dns/cloudflare) plugins, based on the official `caddy` image.

It also bundles [Tailscale](https://tailscale.com) (`tailscale`/`tailscaled`), so the container can join a tailnet before Caddy starts. This is handled by `entrypoint.sh`, which:

- Sense-checks the standard Tailscale environment variables below and prints a warning to stderr for any that are unset (this does not stop the container from starting).
- Starts `tailscaled` (userspace networking by default) and runs `tailscale up`.
- Then hands off to the Caddy `CMD`.

| Variable                    | Default                             | Purpose                                             |
|------------------------------|--------------------------------------|------------------------------------------------------|
| `TS_AUTHKEY`                 | _(unset)_                            | Auth key used to join the tailnet non-interactively   |
| `TS_HOSTNAME`                | _(unset)_                            | Hostname to advertise on the tailnet                  |
| `TS_STATE_DIR`               | `/var/lib/tailscale`                  | Directory used to persist Tailscale state             |
| `TS_SOCKET`                  | `/var/run/tailscale/tailscaled.sock`  | Path to the `tailscaled` control socket               |
| `TS_USERSPACE`               | `true`                                | Use userspace networking (no `/dev/net/tun` needed)   |
| `TS_ACCEPT_DNS`               | _(unset)_                            | Passed to `tailscale up --accept-dns`                 |
| `TS_ROUTES`                  | _(unset)_                            | Subnets to advertise via `--advertise-routes`         |
| `TS_EXTRA_ARGS`               | _(unset)_                            | Extra flags appended to `tailscale up`                |
| `TS_TAILSCALED_EXTRA_ARGS`   | _(unset)_                            | Extra flags appended to `tailscaled`                  |

The Tailscale version installed is pinned in the Dockerfile and can be overridden with `--build-arg TAILSCALE_VERSION=x.y.z`.
