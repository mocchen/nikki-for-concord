中文 | [English](README.md)

# Nikki for Concord

基于 [Nikki](https://github.com/nikkinikki-org/OpenWrt-nikki) 的 Concord-only 分支：在 OpenWrt 上管理透明代理，但核心只使用 Concord。

防火墙、访问控制、订阅/profile、mixin 和 LuCI 页面来自 Nikki；移除了 Mihomo 核心包和 Mihomo 专用选项。

## 环境要求

- OpenWrt >= 24.10
- Linux Kernel >= 5.13
- firewall4
- 适用于路由器架构的 Concord 二进制。当前仓库暂不包含 Concord 核心包。

## 配置 Concord

Nikki 使用的核心命令：

```sh
concord -t -c /etc/nikki/run/config.yaml
concord run -d <core_home>
# core_home 不是 /etc/nikki/run 时：
concord run -d <core_home> -c /etc/nikki/run/config.yaml
```

默认配置：

```text
nikki.config.core_binary=/usr/bin/concord
nikki.config.core_home=/etc/nikki/run
```

可在 LuCI 的 **Nikki -> 插件配置** 中修改，也可以使用 UCI：

```sh
uci set nikki.config.core_binary='/path/to/concord'
uci set nikki.config.core_home='/path/to/concord-home'
uci commit nikki
```

当 `core_home` 不是 `/etc/nikki/run` 时，启动前会把运行目录中缺失的 `GeoSite.dat`、GeoIP 数据库、`rules/` 和 `providers/` 复制到核心数据目录；核心数据目录中已有的文件不会被覆盖。该目录必须是 root 可写且重启后保留的持久目录。

## Dashboard

Concord 不提供 Mihomo 的 `/ui/` 和 `/upgrade/ui`。**打开面板** 按钮会打开路由器 Web 服务的 `/dashboard/`，并通过 `api` 查询参数传入控制器地址。请将面板部署到 `/www/dashboard/`。**更新面板** 按钮已移除。

## 与上游 Nikki 的差异

- 移除 `mihomo-meta` 和 `mihomo-alpha` 包；Nikki 依赖外部提供的 Concord 二进制。
- 不支持 API TLS（`external-controller-tls`、`tls`）和 Mihomo 的 external UI 配置。
- 移除 Go 运行时选项（`GOMAXPROCS`、`GOMEMLIMIT`、`SAFE_PATHS`、`QUIC_GO_DISABLE_*`、`SKIP_SYSTEM_IPV6_CHECK`）。
- 不使用 `GeoIP.dat`/DAT 模式；GeoIP 使用 MMDB（`geoip.metadb` / `Country.mmdb`）。
- 不再生成 `tun.stack`、`tun.gso`、`tun.gso-max-size`；Concord 使用自己的 TUN 实现。
- rule-provider 使用 `size-limit` 字段。

## 编译

```sh
# 把这个分支添加为 feed，例如：
# src-git nikki https://github.com/<your-fork>/OpenWrt-nikki.git;concord
./scripts/feeds update -a
./scripts/feeds install -a
make package/nikki/compile V=s
make package/luci-app-nikki/compile V=s
```

编译结果位于 `bin/packages/your_architecture/nikki`。

安装 `nikki`、`luci-app-nikki` 和可选的 `luci-i18n-nikki-zh-cn`，然后放置 Concord 二进制并设置 `core_binary` / `core_home`。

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

## 许可证和致谢

Nikki 使用 GPL-3.0-or-later。本分支保留上游历史和贡献者：

- [nikkinikki-org/OpenWrt-nikki](https://github.com/nikkinikki-org/OpenWrt-nikki)
- [@ApoisL](https://github.com/apoiston)
- [@xishang0128](https://github.com/xishang0128)
