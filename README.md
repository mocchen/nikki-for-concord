中文 | [English](README.en.md)

# Nikki for Concord

基于 [Nikki](https://github.com/nikkinikki-org/OpenWrt-nikki) 的 Concord-only 分支：在 OpenWrt 上管理透明代理，但核心只使用 Concord。

防火墙、访问控制、订阅/profile、mixin 和 LuCI 页面来自 Nikki；移除了 Mihomo 核心包和 Mihomo 专用选项。包名、UCI、服务名、配置目录和 LuCI 路径均已改为 `nikki-for-concord`，可和原版 Nikki 同时安装。

## 下载地址

- Concord 核心：[https://github.com/concord-net/concord/releases](https://github.com/concord-net/concord/releases)
- Dashboard 控制面板：[https://github.com/mocchen/Concord-control-dashboard/releases](https://github.com/mocchen/Concord-control-dashboard/releases)

### 下载太慢？使用加速链接

核心和 Dashboard 的 Release 下载默认直连 GitHub。如果下载速度慢或失败，可以在 **Nikki for Concord -> App Config** 中把 **GitHub Download Accelerator** 填成加速链接前缀（例如 `https://gh-proxy.com/`），Nikki 会把下载地址替换为 `<前缀>/<GitHub Release 文件地址>`，并在下载后继续校验 SHA-256；留空则直连 GitHub。这个设置同时作用于核心和 Dashboard 的下载，Release 元数据请求仍直接访问 `api.github.com`。也可以用 UCI 配置：

```sh
uci set nikki-for-concord.config.github_accelerate_url='https://gh-proxy.com/'
uci commit nikki-for-concord
```

## 环境要求

- OpenWrt >= 24.10
- Linux Kernel >= 5.13
- firewall4
- 可自动下载的 Concord 核心，或在其他架构上自行准备（见下文「核心下载与更新」）
- 官方 Linux musl 构建需要 `libstdcpp6` 和 `libgcc1`（OpenWrt 包名，已加入软件包依赖）

## 安装插件

安装流程概览：**安装插件 → 添加 Profile → 启用并保存 → 自动下载核心 → 自动下载 Dashboard → 校验并启动核心**。

安装插件时只会安装插件、LuCI 页面和依赖，不会立即下载 Concord 核心或 Dashboard；它们会在启用并启动服务时自动下载。

1. 打开 [Releases](https://github.com/mocchen/nikki-for-concord/releases)，按路由器架构和 OpenWrt 版本下载对应的 `.tar.gz`：
   - `aarch64_generic`：常见 ARM64 设备（如 u30）
   - `x86_64`：x86_64 设备
    - `openwrt-25.12` 使用 `.apk` 包，`openwrt-24.10` 使用 `.ipk` 包

   可以用 `uname -m` 和 `cat /etc/openwrt_release` 查看架构和版本。

   归档内包含主插件 `nikki-for-concord`、LuCI 应用 `luci-app-nikki-for-concord`，以及以下可选语言包：
   - `luci-i18n-nikki-for-concord-es`：西班牙语
   - `luci-i18n-nikki-for-concord-ru`：俄语
   - `luci-i18n-nikki-for-concord-zh-cn`：简体中文
   - `luci-i18n-nikki-for-concord-zh-tw`：繁体中文

   执行 `*.apk` / `*.ipk` 会把这些包全部安装；如果只需要一种界面语言，也可以只安装对应语言包。语言包不影响功能。
2. 把归档上传到路由器并解压。以 u30（`aarch64_generic`、OpenWrt 25.12）为例：

   ```sh
   mkdir -p /tmp/nikki-for-concord
   tar -xzf nikki-for-concord-aarch64_generic-openwrt-25.12.tar.gz -C /tmp/nikki-for-concord
   apk add --allow-untrusted /tmp/nikki-for-concord/*.apk
   ```

   OpenWrt 24.10 使用 `opkg`：

   ```sh
   opkg install /tmp/nikki-for-concord/*.ipk
   ```

   通过 `apk` / `opkg` 安装时，包声明的依赖会从路由器已配置的官方软件源自动安装（需要能访问软件源；可先执行 `apk update` / `opkg update`）。如果通过 LuCI 的 **System -> Software -> Upload Package** 单独上传，请先安装 `nikki-for-concord`，再安装 `luci-app-nikki-for-concord` 和语言包。

   如果只安装单个语言包，以简体中文为例，可以用下面的命令代替上面的整包安装：

   OpenWrt 25.12（`apk`）：

   ```sh
   apk add --allow-untrusted \
     /tmp/nikki-for-concord/nikki-for-concord-*.apk \
     /tmp/nikki-for-concord/luci-app-nikki-for-concord-*.apk \
     /tmp/nikki-for-concord/luci-i18n-nikki-for-concord-zh-cn-*.apk
   ```

   OpenWrt 24.10（`opkg`）：

   ```sh
   opkg install \
     /tmp/nikki-for-concord/nikki-for-concord_*.ipk \
     /tmp/nikki-for-concord/luci-app-nikki-for-concord_*.ipk \
     /tmp/nikki-for-concord/luci-i18n-nikki-for-concord-zh-cn_*.ipk
   ```

   其他语言把 `zh-cn` 换成 `zh-tw`、`es` 或 `ru` 即可。
3. 刷新 LuCI，进入 **Services -> Nikki for Concord**。
4. 在 **Profile** 页面添加或导入配置（也可以添加订阅并点击 **Update**）。
5. 到 **App Config** 选择 Profile（也可以先填写 **GitHub Download Accelerator**），勾选 **Enable** 并保存应用。
6. 保存后服务启动。首次启用且对应文件不存在时，会按顺序自动：
   - 下载并安装 Concord 核心（`auto_download_core=1`）
   - 下载并安装 Dashboard（`auto_download_dashboard=1`）
   - 生成 Profile 配置、运行校验并启动核心

   下载是在服务启动过程中同步完成的，不是在安装软件包时下载，也不是独立的后台任务。首次可能需要等待几秒到十几秒，可在 **Log -> App Log** 查看进度。`aarch64` / `x86_64` 以外的架构需要自行准备核心。
7. 核心和 Dashboard 已存在时，后续启动不会重复下载。在 **App Config** 点击 **Update Core** / **Update Dashboard**，或执行 `/etc/init.d/nikki-for-concord update_core` / `update_dashboard` 可手动更新。

## 核心下载与更新

`nikki-for-concord` 不包含 Concord 核心，但在 `aarch64` 和 `x86_64` 的 OpenWrt 上支持自动下载官方最新的 Linux musl 稳定版。默认 `auto_download_core=1`：启动时如果 `core_binary` 不存在或不可执行，Nikki 会从 [concord-net/concord](https://github.com/concord-net/concord/releases) 获取最新稳定版，校验 SHA-256，把 `concord` 和 `libconcord_tsnet.so` 安装到 `core_binary` 所在目录，然后继续启动。也可以在 LuCI 的 **Nikki for Concord -> App Config** 中点击 **Update Core**，或执行 `/etc/init.d/nikki-for-concord update_core` 手动下载/更新。

自动下载目前只支持 `aarch64` 和 `x86_64`；其他架构请手动安装。要关闭自动下载，可设置：

```sh
uci set nikki-for-concord.config.auto_download_core='0'
uci commit nikki-for-concord
```

手动安装时，把 `core_binary` 指向一个与路由器架构匹配、具有可执行权限的 Concord 二进制。若 `auto_download_core=0` 且默认路径 `/usr/bin/concord` 不存在，启动日志会显示 `Core is not executable.`，然后退出。示例（按自己的实际路径修改）：

```sh
mkdir -p /root/concord
cp /path/to/concord /root/concord/concord
chmod +x /root/concord/concord

# 官方 tar.gz 发行包已带 libconcord_tsnet.so，请和 concord 放在同目录
# cp /path/to/libconcord_tsnet.so /root/concord/

uci set nikki-for-concord.config.core_binary='/root/concord/concord'
uci set nikki-for-concord.config.core_home='/root/concord/home'
uci commit nikki-for-concord
/etc/init.d/nikki-for-concord restart
```

`libconcord_tsnet.so` 是可选的 Tailscale 组件，官方 `.tar.gz` 发行包已包含它。自行编译时，普通 `cargo build` 只会把它生成到 `target/.../build/concord-tsnet-*/out/`，不会自动复制到 `concord` 同目录；需要 Tailscale 时，请用 `cargo xtask dist --target <triple> --out <dir>` 构建完整发行目录，或把构建目录里的该文件复制到 `concord` 旁边。编译时缺少适配的 Go 工具链或 C 编译器/cgo 时，构建脚本会跳过它，只打印 warning；可设置 `CONCORD_TSNET_REQUIRED=1` 强制要求生成。不使用 `mesh.tailscale` 时不需要该库。

## 配置 Concord

Nikki for Concord 使用的核心命令：

```sh
concord -t -c /etc/nikki-for-concord/run/config.yaml
concord run -d <core_home>
# core_home 不是 /etc/nikki-for-concord/run 时：
concord run -d <core_home> -c /etc/nikki-for-concord/run/config.yaml
```

默认配置：

```text
nikki-for-concord.config.core_binary=/usr/bin/concord
nikki-for-concord.config.core_home=/etc/nikki-for-concord/run
```

可在 LuCI 的 **Nikki for Concord -> 插件配置** 中修改，也可以使用 UCI：

```sh
uci set nikki-for-concord.config.core_binary='/path/to/concord'
uci set nikki-for-concord.config.core_home='/path/to/concord-home'
uci commit nikki-for-concord
```

当 `core_home` 不是 `/etc/nikki-for-concord/run` 时，启动前会把运行目录中缺失的 `GeoSite.dat`、GeoIP 数据库、`rules/` 和 `providers/` 复制到核心数据目录；核心数据目录中已有的文件不会被覆盖。该目录必须是 root 可写且重启后保留的持久目录。

## Dashboard

Nikki 适配 Concord v0.1.1 的 `external-ui`：把 Dashboard 文件放在 `core_home` 下的 `ui_path`（默认 `core_home/ui`），并在生成的运行配置中设置 `external-ui: ui`，由 Concord 在 `http://<路由器地址>:<API端口>/ui/` 提供。**打开面板** 按钮会使用当前访问地址和配置的 API 端口打开这个 `/ui/` 地址，URL 中不带 `api`、`secret` 或其他查询参数。Dashboard 与 API 同源，会自动识别控制器地址；首次使用或密钥变化时，在面板连接设置中填写并保存密钥即可。

Dashboard 使用 [mocchen/Concord-control-dashboard](https://github.com/mocchen/Concord-control-dashboard) 的最新 Release ZIP。默认 `auto_download_dashboard=1`：启动时如果 `core_home/ui/index.html` 不存在，会自动获取最新稳定 Release、校验 SHA-256 并安装静态文件。也可以在 **App Config** 点击 **Update Dashboard**，或执行 `/etc/init.d/nikki-for-concord update_dashboard` 手动更新；更新后会重启服务以重新加载 `external-ui`。要关闭自动下载：

```sh
uci set nikki-for-concord.config.auto_download_dashboard='0'
uci commit nikki-for-concord
```

`external-ui-url` 不生效，面板由 Nikki 自己下载。`/ui/` 下的文件不需要密钥即可访问，请勿把密钥或其他私有文件放进该目录。

## Mixin 脚本

Nikki 还支持类似 FlClash 的 JavaScript 混入脚本，由插件用 QuickJS（`qjs`）自己执行，不再依赖 Concord 的 recipe。脚本文件为：

```text
/etc/nikki-for-concord/mixin.js
```

脚本入口与 FlClash 相同：接收完整配置对象 `config`，修改后返回它。例如：

```js
function main(config) {
    config.rules = [
        "DOMAIN-SUFFIX,example.com,DIRECT",
        ...(config.rules || []),
    ];
    return config;
}
```

JS 混入脚本需要 OpenWrt 25.12 或更新版本和 `quickjs` 包（25.12 包的依赖会自动选择它；如果未安装，请执行 `apk add quickjs`）；OpenWrt 24.10 暂时不支持。

使用方法：

1. 在 LuCI 的 **Editor** 页面选择 **File for Mixin Script**，编辑并保存脚本。
2. 在 **Mixin Option -> Mixin Script** 中勾选 **Enable**，保存并应用（或重启服务）。

也可以使用远程脚本：在 **Mixin Option -> Mixin Script** 的 **Remote Mixin Script URL** 中填入 JavaScript 的 URL，并启用 **Mixin Script**。远程地址非空时优先于 Editor 中编辑的本地 `mixin.js`；每次启动或重载都会重新下载，并缓存到 `/etc/nikki-for-concord/mixin.remote.js`。下载失败时会使用缓存，没有缓存则启动失败。修改脚本 URL 后保存并应用，或重启服务，即可使用新脚本。

脚本在 LuCI Mixin Option 和 `mixin.yaml` 合并之后、最终校验和启动核心之前由 `qjs` 执行，可以修改 `proxies`、`proxy-groups`、`rules`、`dns` 等配置。`console` 的输出会写入核心日志；脚本只能使用标准 JavaScript 和 `console`，没有文件和网络访问能力。入口语法与 FlClash 相同，但不支持 ES Module 的 `import`/`export`，也不是所有 FlClash 扩展 API 都能使用。脚本返回 `null` 或 `undefined` 时会保留原配置。`external-controller`、`secret`、`external-controller-cors`、`external-ui` 和 `external-ui-name` 由 Nikki 管理，脚本执行后会被还原。

脚本返回的配置会直接写回，不再经过 Concord 的序列化，也不会带入 Concord 自动补全的默认配置。脚本执行超时（20 秒）、内存超出限制（128 MiB）或得到的配置无效时，服务不会启动，错误会写入核心日志。

原来的 YAML `mixin.yaml`（**Mixin File Content**）仍可继续使用；脚本在它之后执行，两者可以同时启用。如果脚本执行失败，服务不会启动，错误会写入核心日志。

## MITM 去广告与请求改写

**Mixin Option -> MITM 配置** 可以配置 Concord 的 MITM 引擎。启用后，匹配 **MITM 主机名** 的 HTTPS 流量会由 Concord 使用本机 CA 动态签发证书并解密，然后按配置执行 URL、请求头、正文改写，或返回本地映射、模拟请求正文、运行脚本。

- **MITM 主机名**：只填需要解密的域名，支持 `example.com`、`*.example.com`，可带端口。不要把所有域名都加进去。
- **解密 TLS / 阻断 QUIC / 向客户端提供 HTTP/2**：HTTPS 去广告一般保持解密 TLS 和阻断 QUIC 开启；HTTP/2 默认关闭。
- **URL 重写 / 头部重写 / 正文重写 / 本地映射 / 请求正文模拟**：按 Concord 的 rewrite 语法填写。**脚本** 中填写形如 `name = type=http-response,pattern=...,script-path=...,requires-body=true` 的脚本项，脚本文件放在 `<core_home>/mitm/resources/`。
- **CA 证书**：显示证书指纹和有效期。**下载 CA 证书** 使用 `http://<路由器地址>/nikki-mitm-ca.crt`，也可以重新生成。CA 文件位于 `<core_home>/mitm/ca.crt` 和 `ca.key`；`core_home` 默认是 `/etc/nikki-for-concord/run`，可在 `nikki-for-concord.config.core_home` 中修改。**重新生成 CA 后，所有已信任旧 CA 的客户端都必须重新安装并信任新证书。**
- **Loon 模块**：可以直接管理 Loon / Surge 模块。点 **添加** 填写模块名和相对路径（相对 `<core_home>/mitm/`）；点 **从 URL 导入 Loon 模块** 会下载 `.lpx` / `.plugin` 到 `<core_home>/mitm/modules/` 并自动创建记录。启用、编辑、拖动排序、删除后点 **保存并应用** 生效。删除模块并应用后，不再被引用的模块文件会自动清理；停用模块不会删除文件。模块里的 `[Rule]`、`[Rewrite]`、`[Script]`、`[MITM]` 按 Concord 的模块读取规则生效，无法识别的行会在核心日志中给出 warning。**模块文件** 只接受相对路径，不能直接填 URL；远程导入请用「从 URL 导入 Loon 模块」按钮。

**客户端必须完全信任 CA（重要）**：只下载或安装证书是不够的。客户端无法完全信任本机 CA 时，TLS 握手会拒绝 Concord 签发的证书，核心日志会出现 `refused the certificate for ...`；此时该客户端的 **MITM 解密、改写和脚本都不会生效**，对应连接也会失败，可能表现为 App 无法加载内容。iOS 安装描述文件后，还必须在 **设置 -> 通用 -> 关于本机 -> 证书信任设置** 中打开完全信任。**Android 上要使用 MITM 必须 root**：Android 7.0+ 的 App 默认不信任用户安装的 CA（除非应用自己允许），需要 root 后把 CA 安装到系统 CA 证书区，才能让多数 App 信任。未 root 的设备不要指望 MITM 脚本生效，只能使用不依赖 MITM 的域名拦截规则。客户端做了证书固定（pinning）时同样无法解密；遇到证书被拒绝或固定证书的情况，应停用相关模块，避免连接失败。

**国内流量**：如果开启了 **代理配置 -> 绕过 -> 绕过中国大陆 IP / 绕过中国大陆 IP6**，命中的国内 IP 流量会在 nftables 层直接绕过 Concord，不会进入 MITM。要改写国内 App 的请求，需要关闭这两个绕过选项；关闭后流量仍由规则决定直连或代理，只是会先经过 Concord。

## 订阅更新

在 **Profile** 页面点击订阅的 **Update** 并更新成功后，如果该订阅是当前使用的 Profile 且服务已经启用，Nikki 会自动重启服务，让新配置立即生效。更新其他未使用的订阅只会更新文件，不会重启当前服务。

## 与上游 Nikki 的差异

- 移除 `mihomo-meta` 和 `mihomo-alpha` 包；Nikki 不包含 Concord 核心，但在 `aarch64` / `x86_64` 上会在核心缺失时自动下载官方 musl 版本，也可手动更新。
- 新包名是 `nikki-for-concord` 和 `luci-app-nikki-for-concord`；UCI、init、日志目录、LuCI 菜单和 rpcd 对象都使用独立命名，不会覆盖原版 Nikki。
- 不支持 API TLS（`external-controller-tls`、`tls`）；支持 Concord 的 `external-ui`（由核心在 `/ui/` 提供 Dashboard），但不支持 `external-ui-url`，面板由 Nikki 下载。
- 移除 Go 运行时选项（`GOMAXPROCS`、`GOMEMLIMIT`、`SAFE_PATHS`、`QUIC_GO_DISABLE_*`、`SKIP_SYSTEM_IPV6_CHECK`）。
- 不使用 `GeoIP.dat`/DAT 模式；GeoIP 使用 MMDB（`geoip.metadb` / `Country.mmdb`）。
- 不再生成 `tun.stack`、`tun.gso`、`tun.gso-max-size`；Concord 使用自己的 TUN 实现。
- rule-provider 使用 `size-limit` 字段。

## 编译

```sh
# 把这个分支添加为 feed，例如：
# src-git nikki https://github.com/mocchen/nikki-for-concord.git;concord
./scripts/feeds update -a
./scripts/feeds install -a
make package/nikki-for-concord/compile V=s
make package/luci-app-nikki-for-concord/compile V=s
```

编译结果位于 `bin/packages/your_architecture/nikki`。

安装 `nikki-for-concord`、`luci-app-nikki-for-concord` 和可选的 `luci-i18n-nikki-for-concord-zh-cn`。在 `aarch64` / `x86_64` 上，缺少核心时默认会自动下载；也可手动放置 Concord 二进制并设置 `core_binary` / `core_home`。

安装可以和原版 Nikki 共存，但**不要同时启用两个服务**：默认监听端口仍相同（mixed 7890、API 9090、DNS 1053 等）。要同时运行，需要分别修改端口、DNS、TUN 网卡和防火墙配置。

## 依赖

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
- quickjs（仅 OpenWrt 25.12 的 JS 混入脚本）

## 许可证和致谢

Nikki 使用 GPL-3.0-or-later。本分支保留上游历史和贡献者：

- [nikkinikki-org/OpenWrt-nikki](https://github.com/nikkinikki-org/OpenWrt-nikki)
- [@ApoisL](https://github.com/apoiston)
- [@xishang0128](https://github.com/xishang0128)
