English | [中文](README.zh.md)

# Nikki for Concord

A Concord-only fork of [Nikki](https://github.com/nikkinikki-org/OpenWrt-nikki): transparent proxy management for OpenWrt with Concord as the proxy core.

The firewall, access control, profile/subscription management, mixin and LuCI pages come from Nikki. The Mihomo core packages and Mihomo-only options have been removed. The package, UCI, service, config directory and LuCI namespaces all use `nikki-for-concord`, so it can be installed alongside upstream Nikki.

## Prerequisites

- OpenWrt >= 24.10
- Linux Kernel >= 5.13
- firewall4
- A Concord binary built for the router's architecture. This repository does not contain a Concord core package yet.

## Configure Concord

The core subcommands used by Nikki for Concord are:

```sh
concord -t -c /etc/nikki-for-concord/run/config.yaml
concord run -d <core_home>
# or, when core_home is not /etc/nikki-for-concord/run:
concord run -d <core_home> -c /etc/nikki-for-concord/run/config.yaml
```

The defaults are:

```text
nikki-for-concord.config.core_binary=/usr/bin/concord
nikki-for-concord.config.core_home=/etc/nikki-for-concord/run
```

Change them in LuCI under **Nikki for Concord -> App Config**, or with UCI:

```sh
uci set nikki-for-concord.config.core_binary='/path/to/concord'
uci set nikki-for-concord.config.core_home='/path/to/concord-home'
uci commit nikki-for-concord
```

If `core_home` differs from `/etc/nikki-for-concord/run`, missing files in the run directory (`GeoSite.dat`, GeoIP databases, `rules/` and `providers/`) are copied to the core home before start. Existing files in the core home are kept. The core home must be a persistent directory writable by root.

## Dashboard

Concord does not serve Mihomo's `/ui/` or `/upgrade/ui` endpoints. The **Open Dashboard** button opens `/dashboard/` on the router's web server and passes the controller address and secret in the `api` and `secret` query parameters. Deploy the dashboard under `/www/dashboard/`. The **Update Dashboard** button was removed.

## Differences from upstream Nikki

- The `mihomo-meta` and `mihomo-alpha` packages were removed; Nikki depends on an externally supplied Concord binary.
- The packages are now `nikki-for-concord` and `luci-app-nikki-for-concord`; UCI, init, log directory, LuCI menu and rpcd object use their own names and do not overwrite upstream Nikki.
- API TLS (`external-controller-tls`, `tls`) and Mihomo's external UI settings are not available.
- Go runtime options (`GOMAXPROCS`, `GOMEMLIMIT`, `SAFE_PATHS`, `QUIC_GO_DISABLE_*`, `SKIP_SYSTEM_IPV6_CHECK`) were removed.
- `GeoIP.dat` / DAT mode is not used; GeoIP uses MMDB (`geoip.metadb` / `Country.mmdb`).
- `tun.stack`, `tun.gso` and `tun.gso-max-size` are not emitted; Concord uses its own TUN stack.
- Rule providers use the `size-limit` key.

## Build

```sh
# add this fork as a feed, for example:
# src-git nikki https://github.com/mocchen/nikki-for-concord.git;concord
./scripts/feeds update -a
./scripts/feeds install -a
make package/nikki-for-concord/compile V=s
make package/luci-app-nikki-for-concord/compile V=s
```

The packages are written under `bin/packages/your_architecture/nikki`.

Install `nikki-for-concord`, `luci-app-nikki-for-concord` and optionally `luci-i18n-nikki-for-concord-zh-cn`, then copy or install the Concord binary and set `core_binary` / `core_home`.

It can be installed alongside upstream Nikki, but **do not enable both services at the same time**: the default listen ports are still the same (mixed 7890, API 9090, DNS 1053, etc.). To run both, change their ports, DNS, TUN interface and firewall settings separately.

## Dependencies

- ca-bundle
- curl
- yq
- firewall4
- ip-full
- kmod-inet-diag
- kmod-nft-socket
- kmod-nft-tproxy
- kmod-tun
- kmod-dummy

## License and credits

Nikki is licensed under GPL-3.0-or-later. This fork keeps the upstream history and credits:

- [nikkinikki-org/OpenWrt-nikki](https://github.com/nikkinikki-org/OpenWrt-nikki)
- [@ApoisL](https://github.com/apoiston)
- [@xishang0128](https://github.com/xishang0128)
