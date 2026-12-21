中文 | [English](README.en.md)

# Nikki for Concord

基于 [Nikki](https://github.com/nikkinikki-org/OpenWrt-nikki) 的 Concord-only 分支：在 OpenWrt 上管理透明代理，但核心只使用 Concord。

防火墙、访问控制、订阅/profile、mixin 和 LuCI 页面来自 Nikki；移除了 Mihomo 核心包和 Mihomo 专用选项。包名、UCI、服务名、配置目录和 LuCI 路径均已改为 `nikki-for-concord`，可和原版 Nikki 同时安装。

## 下载地址

- Concord 核心：[https://github.com/concord-net/concord/releases](https://github.com/concord-net/concord/releases)
- Dashboard 控制面板：[https://github.com/mocchen/Concord-control-dashboard](https://github.com/mocchen/Concord-control-dashboard)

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

## 环境要求

- OpenWrt >= 24.10
- Linux Kernel >= 5.13
- firewall4
- 可自动下载的 Concord 核心，或在其他架构上自行准备（见上一节）
- 官方 Linux musl 构建需要 `libstdcpp6` 和 `libgcc1`（OpenWrt 包名，已加入软件包依赖）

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

Concord 不提供 Mihomo 的 `/ui/` 和 `/upgrade/ui`。**打开面板** 按钮会打开路由器 Web 服务的 `/dashboard`，URL 中不带 `api`、`secret` 或其他查询参数。点击按钮时，Nikki 会把根据当前访问地址生成的控制器地址（如 `http://<路由器地址>:9090`）写入同源 Dashboard 的浏览器 `localStorage`（键 `concord.dashboard.api`），所以无论通过哪个 IP 或主机名访问 OpenWrt 都能使用对应地址，同时不会把密钥放进 URL。Dashboard 的源码和文件从 [mocchen/Concord-control-dashboard](https://github.com/mocchen/Concord-control-dashboard) 获取，部署到 `/www/dashboard/`；首次使用或密钥变化时在面板连接设置中填写密钥。**更新面板** 按钮已移除。

## 与上游 Nikki 的差异

- 移除 `mihomo-meta` 和 `mihomo-alpha` 包；Nikki 不包含 Concord 核心，但在 `aarch64` / `x86_64` 上会在核心缺失时自动下载官方 musl 版本，也可手动更新。
- 新包名是 `nikki-for-concord` 和 `luci-app-nikki-for-concord`；UCI、init、日志目录、LuCI 菜单和 rpcd 对象都使用独立命名，不会覆盖原版 Nikki。
- 不支持 API TLS（`external-controller-tls`、`tls`）和 Mihomo 的 external UI 配置。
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

## 许可证和致谢

Nikki 使用 GPL-3.0-or-later。本分支保留上游历史和贡献者：

- [nikkinikki-org/OpenWrt-nikki](https://github.com/nikkinikki-org/OpenWrt-nikki)
- [@ApoisL](https://github.com/apoiston)
- [@xishang0128](https://github.com/xishang0128)
