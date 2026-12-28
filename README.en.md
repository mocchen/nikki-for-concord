[中文](README.md) | English

# Nikki for Concord

A Concord-only fork of [Nikki](https://github.com/nikkinikki-org/OpenWrt-nikki): transparent proxy management for OpenWrt with Concord as the proxy core.

The firewall, access control, profile/subscription management, mixin and LuCI pages come from Nikki. The Mihomo core packages and Mihomo-only options have been removed. The package, UCI, service, config directory and LuCI namespaces all use `nikki-for-concord`, so it can be installed alongside upstream Nikki.

## Downloads

- Concord core: [https://github.com/concord-net/concord/releases](https://github.com/concord-net/concord/releases)
- Dashboard: [https://github.com/mocchen/Concord-control-dashboard/releases](https://github.com/mocchen/Concord-control-dashboard/releases)

### Slow downloads? Use an accelerator

Core and Dashboard release downloads use GitHub directly by default. If downloads are slow or fail, set the **GitHub Download Accelerator** field in **Nikki for Concord -> App Config** to an accelerator URL prefix (for example `https://gh-proxy.com/`). Nikki turns the download URL into `<prefix>/<GitHub release asset URL>` and still verifies its SHA-256 after downloading; leave it empty to use GitHub directly. The setting applies to both core and Dashboard downloads; release metadata requests still go directly to `api.github.com`. UCI equivalent:

```sh
uci set nikki-for-concord.config.github_accelerate_url='https://gh-proxy.com/'
uci commit nikki-for-concord
```

## Prerequisites

- OpenWrt >= 24.10
- Linux Kernel >= 5.13
- firewall4
- A downloadable Concord core, or a manually supplied core on other architectures (see Core download and updates below)
- Official Linux musl builds require `libstdcpp6` and `libgcc1` (OpenWrt package names; included in the package dependencies)

## Install the plugin

Installation flow: **install the plugin → add a Profile → enable and save → download the core → download the Dashboard → validate and start the core**.

Installing the plugin only installs the plugin, LuCI pages and dependencies. It does not download the Concord core or Dashboard immediately; they are downloaded when you enable and start the service.

1. Open [Releases](https://github.com/mocchen/nikki-for-concord/releases) and download the `.tar.gz` matching your router architecture and OpenWrt version:
   - `aarch64_generic`: common ARM64 devices (such as the u30)
   - `x86_64`: x86_64 devices
   - `openwrt-25.12` uses `.apk` packages; `openwrt-24.10` uses `.ipk` packages

   Check your architecture and version with `uname -m` and `cat /etc/openwrt_release`.

   The archive contains the main `nikki-for-concord` package, the `luci-app-nikki-for-concord` LuCI app and these optional language packages:
   - `luci-i18n-nikki-for-concord-es`: Spanish
   - `luci-i18n-nikki-for-concord-ru`: Russian
   - `luci-i18n-nikki-for-concord-zh-cn`: Simplified Chinese
   - `luci-i18n-nikki-for-concord-zh-tw`: Traditional Chinese

   Installing `*.apk` / `*.ipk` installs all of them; install only the language package you need if you prefer. Language packages are optional and do not affect functionality.
2. Upload the archive to the router and extract it. For a u30 (`aarch64_generic`, OpenWrt 25.12):

   ```sh
   mkdir -p /tmp/nikki-for-concord
   tar -xzf nikki-for-concord-aarch64_generic-openwrt-25.12.tar.gz -C /tmp/nikki-for-concord
   apk add --allow-untrusted /tmp/nikki-for-concord/*.apk
   ```

   On OpenWrt 24.10, use `opkg`:

   ```sh
   opkg install /tmp/nikki-for-concord/*.ipk
   ```

   `apk` / `opkg` installs the dependencies declared by the packages from the router's configured official feeds automatically (feed access is required; run `apk update` / `opkg update` first if needed). If uploading individually in LuCI under **System -> Software -> Upload Package**, install `nikki-for-concord` first, then `luci-app-nikki-for-concord` and the language packages.

   To install only one language pack, for example Simplified Chinese, use the following commands instead of installing every package:

   OpenWrt 25.12 (`apk`):

   ```sh
   apk add --allow-untrusted \
     /tmp/nikki-for-concord/nikki-for-concord-*.apk \
     /tmp/nikki-for-concord/luci-app-nikki-for-concord-*.apk \
     /tmp/nikki-for-concord/luci-i18n-nikki-for-concord-zh-cn-*.apk
   ```

   OpenWrt 24.10 (`opkg`):

   ```sh
   opkg install \
     /tmp/nikki-for-concord/nikki-for-concord_*.ipk \
     /tmp/nikki-for-concord/luci-app-nikki-for-concord_*.ipk \
     /tmp/nikki-for-concord/luci-i18n-nikki-for-concord-zh-cn_*.ipk
   ```

   For another language, replace `zh-cn` with `zh-tw`, `es`, or `ru`.
3. Refresh LuCI and open **Services -> Nikki for Concord**.
4. Add or import a profile on the **Profile** page (or add a subscription and click **Update**).
5. In **App Config**, select the profile (you can also set **GitHub Download Accelerator** first), enable **Enable** and save.
6. After saving, the service starts. On the first start, when the files are missing, Nikki automatically:
   - downloads and installs the Concord core (`auto_download_core=1`)
   - downloads and installs the Dashboard (`auto_download_dashboard=1`)
   - generates the Profile configuration, runs validation and starts the core

   These downloads run synchronously during service startup, not during package installation and not as a separate background task. The first start may take a few seconds to tens of seconds; check **Log -> App Log** for progress. Architectures other than `aarch64` and `x86_64` require a manually supplied core.
7. If the core and Dashboard already exist, later starts skip the downloads. Use **Update Core** / **Update Dashboard** in **App Config**, or run `/etc/init.d/nikki-for-concord update_core` / `update_dashboard` to update them manually.

## Core download and updates

`nikki-for-concord` does not bundle a Concord core, but on `aarch64` and `x86_64` OpenWrt it can automatically download the latest official Linux musl stable build. With the default `auto_download_core=1`, if `core_binary` is missing or not executable at startup, Nikki gets the latest stable release from [concord-net/concord](https://github.com/concord-net/concord/releases), verifies its SHA-256, installs `concord` and `libconcord_tsnet.so` in the directory of `core_binary`, and continues starting. You can also click **Update Core** in LuCI under **Nikki for Concord -> App Config**, or run `/etc/init.d/nikki-for-concord update_core` to download or update it manually.

Automatic download currently supports only `aarch64` and `x86_64`; install a suitable core manually on other architectures. To disable automatic download:

```sh
uci set nikki-for-concord.config.auto_download_core='0'
uci commit nikki-for-concord
```

For manual installation, point `core_binary` at a Concord binary that matches the router architecture and is executable. If `auto_download_core=0` and the default `/usr/bin/concord` does not exist, startup logs `Core is not executable.` and exits. Example (adjust paths to your installation):

```sh
mkdir -p /root/concord
cp /path/to/concord /root/concord/concord
chmod +x /root/concord/concord

# The official tar.gz release includes libconcord_tsnet.so; keep it next to concord
# cp /path/to/libconcord_tsnet.so /root/concord/

uci set nikki-for-concord.config.core_binary='/root/concord/concord'
uci set nikki-for-concord.config.core_home='/root/concord/home'
uci commit nikki-for-concord
/etc/init.d/nikki-for-concord restart
```

`libconcord_tsnet.so` is the optional Tailscale component; the official `.tar.gz` releases include it. In a plain `cargo build` it is only built into `target/.../build/concord-tsnet-*/out/` and is not copied next to the `concord` binary automatically. If you need Tailscale, use `cargo xtask dist --target <triple> --out <dir>` to produce the complete distribution directory, or copy that library beside `concord`. When a suitable Go toolchain or C compiler/cgo is missing, the build script skips the library with a warning only; set `CONCORD_TSNET_REQUIRED=1` to make that a failure. The library is not needed unless the profile uses `mesh.tailscale`.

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

Nikki uses Concord v0.1.1's `external-ui` support: the Dashboard files live under `core_home` at `ui_path` (default `core_home/ui`), and the generated runtime configuration sets `external-ui: ui`, so Concord serves them at `http://<router-address>:<API-port>/ui/`. The **Open Dashboard** button opens that `/ui/` URL using the current host and configured API port, with no `api`, `secret`, or other query parameters. Because the Dashboard and API share an origin, the Dashboard detects the controller automatically; enter and save the secret in its connection settings on first use or when it changes.

The Dashboard uses the latest Release ZIP from [mocchen/Concord-control-dashboard](https://github.com/mocchen/Concord-control-dashboard). With the default `auto_download_dashboard=1`, if `core_home/ui/index.html` is missing at startup, Nikki gets the latest stable Release, verifies its SHA-256 and installs the static files. You can also click **Update Dashboard** in **App Config** or run `/etc/init.d/nikki-for-concord update_dashboard` to update it; the service restarts afterwards to reload `external-ui`. To disable automatic download:

```sh
uci set nikki-for-concord.config.auto_download_dashboard='0'
uci commit nikki-for-concord
```

`external-ui-url` has no effect; Nikki downloads the dashboard itself. Files under `/ui/` are served without the controller secret, so do not put secrets or other private files in that directory.

## Mixin script

Nikki also supports a FlClash-style JavaScript mixin script, run by the plugin with QuickJS (`qjs`) and no longer through Concord's recipe support. The script file is:

```text
/etc/nikki-for-concord/mixin.js
```

The entry point is the same as FlClash: it receives the complete `config` object, modifies it and returns it, for example:

```js
function main(config) {
    config.rules = [
        "DOMAIN-SUFFIX,example.com,DIRECT",
        ...(config.rules || []),
    ];
    return config;
}
```

JS mixin scripts require OpenWrt 25.12 or newer and the `quickjs` package (the 25.12 package selects it as a dependency; if it is missing, run `apk add quickjs`). OpenWrt 24.10 is not supported for now.

To use it:

1. In LuCI, choose **File for Mixin Script** on the **Editor** page, edit and save the script.
2. Enable it under **Mixin Option -> Mixin Script**, then save and apply (or restart the service).

You can also use a remote script: enter the JavaScript URL in **Remote Mixin Script URL** under **Mixin Option -> Mixin Script** and enable **Mixin Script**. A non-empty remote URL takes precedence over the local `mixin.js` edited in the Editor. The script is downloaded on every start or reload and cached at `/etc/nikki-for-concord/mixin.remote.js`. If the download fails, the cached copy is used; without a cache, startup fails. Save and apply after changing the script URL, or restart the service, to use the new script.

The script is run by `qjs` after the LuCI Mixin Option and `mixin.yaml` merge, and before final validation and core startup. It can modify `proxies`, `proxy-groups`, `rules`, `dns` and other profile settings. `console` output goes to the core log; scripts only have standard JavaScript and `console`, with no file or network access. The entry point is the same as FlClash, but ES Module `import`/`export` is not supported, and not every FlClash extension API is available. Returning `null` or `undefined` keeps the original configuration. Nikki restores its own `external-controller`, `secret`, `external-controller-cors`, `external-ui` and `external-ui-name` settings after the script runs.

The returned configuration is written as given: it does not pass through Concord's serialization, so the default settings that Concord would fill in are not added. If the script times out (20 seconds), exceeds the memory limit (128 MiB), or produces an invalid profile, the service does not start and the error is written to the core log.

The original YAML `mixin.yaml` (**Mixin File Content**) still works; the script runs after it, and both can be enabled together. If the script fails, the service does not start and the error is written to the core log.

## MITM ad blocking and request rewriting

**Mixin Option -> MITM Config** configures Concord's MITM engine. When enabled, HTTPS traffic matching **MITM Hostnames** is decrypted with certificates signed on the fly by the local CA, so URL, request-header and body rewrites, Map Local, Request Body Mock and scripts can apply.

- **MITM Hostnames**: list only the domains that need decryption. `example.com`, `*.example.com` and entries with a port are accepted. Do not put every domain in the list.
- **Decrypt TLS / Block QUIC / HTTP/2 to Clients**: for HTTPS ad blocking keep Decrypt TLS and Block QUIC on; HTTP/2 to Clients is off by default.
- **URL Rewrite / Header Rewrite / Body Rewrite / Map Local / Request Body Mock**: use Concord's rewrite syntax. **Script** takes entries such as `name = type=http-response,pattern=...,script-path=...,requires-body=true`; script files live in `<core_home>/mitm/resources/`.
- **CA Certificate**: shows the fingerprint and validity dates. **Download CA Certificate** serves `http://<router-address>/nikki-mitm-ca.crt`; the certificate can also be regenerated. The CA files are `<core_home>/mitm/ca.crt` and `ca.key`. `core_home` defaults to `/etc/nikki-for-concord/run` and is set by `nikki-for-concord.config.core_home`. **After regenerating the CA, every client that trusted the old CA must install and trust the new certificate again.**
- **Loon Modules**: manage Loon / Surge modules directly. **Add** takes a module name and a path relative to `<core_home>/mitm/`. **Import Loon Module from URL** downloads a `.lpx` / `.plugin` into `<core_home>/mitm/modules/` and creates the record. Enable, edit, reorder or delete a row and click **Save & Apply**. After a module is deleted and the configuration is applied, files that are no longer referenced are removed; disabling a module keeps its file. The module's `[Rule]`, `[Rewrite]`, `[Script]` and `[MITM]` sections are read by Concord's module reader; unsupported lines are reported as warnings in the core log. **Module File** accepts only a relative path, not a URL; use **Import Loon Module from URL** for remote imports.

**The client must fully trust the CA (important)**: downloading or installing the certificate alone is not enough. If a client does not fully trust the local CA, it rejects the certificate Concord signs during the TLS handshake and the core log shows `refused the certificate for ...`. In that case **MITM decryption, rewrites and scripts do not take effect for that client**, and the connection fails, which can look like an app that cannot load content. On iOS the downloaded profile must also be trusted under **Settings -> General -> About -> Certificate Trust Settings**. **Using MITM on Android requires root**: Android 7.0+ apps do not trust user-installed CAs by default (unless the app opts in), so the CA must be installed into the system CA store on a rooted device before most apps will trust it. Without root, do not expect MITM scripts to work; use only domain-blocking rules that do not depend on MITM. Certificate pinning also prevents decryption; when a certificate is rejected or pinned, disable the affected modules to avoid failed connections.

**Mainland China traffic**: when **Proxy Config -> Bypass -> Bypass China Mainland IP / Bypass China Mainland IP6** is enabled, matching domestic IP traffic bypasses Concord at the nftables layer and never reaches MITM. Turn both bypass options off to rewrite requests from domestic apps. Traffic is still routed DIRECT or through a proxy by the normal rules; it merely passes through Concord first.

## Subscription updates

After a successful subscription **Update** on the **Profile** page, if that subscription is the currently active Profile and the service is enabled, Nikki restarts the service automatically so the new configuration takes effect. Updating an unused subscription only updates its file and does not restart the current service.

## Differences from upstream Nikki

- The `mihomo-meta` and `mihomo-alpha` packages were removed; Nikki does not bundle a Concord core, but on `aarch64` / `x86_64` it downloads the official musl build when the core is missing and can update it manually.
- The packages are now `nikki-for-concord` and `luci-app-nikki-for-concord`; UCI, init, log directory, LuCI menu and rpcd object use their own names and do not overwrite upstream Nikki.
- API TLS (`external-controller-tls`, `tls`) is not available. Concord's `external-ui` is supported (the core serves the Dashboard at `/ui/`), but `external-ui-url` is not supported and Nikki downloads the dashboard itself.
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

Install `nikki-for-concord`, `luci-app-nikki-for-concord` and optionally `luci-i18n-nikki-for-concord-zh-cn`. On `aarch64` / `x86_64`, the core is downloaded automatically when it is missing; you can also supply a Concord binary manually and set `core_binary` / `core_home`.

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
- libgcc1
- libstdcpp6
- quickjs (JS mixin scripts on OpenWrt 25.12 only)

## License and credits

Nikki is licensed under GPL-3.0-or-later. This fork keeps the upstream history and credits:

- [nikkinikki-org/OpenWrt-nikki](https://github.com/nikkinikki-org/OpenWrt-nikki)
- [@ApoisL](https://github.com/apoiston)
- [@xishang0128](https://github.com/xishang0128)
