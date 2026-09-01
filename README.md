# MTProxyL 中文说明

MTProxyL 是一个用于部署、修复和维护 Telegram MTProto 代理的服务器端管理器。它以 Rust 编写的 Telemt 为代理引擎，同时提供命令行菜单、非交互式 CLI、可选 Web 面板和 Telegram 机器人。

## 功能总览

| 模块 | 功能 |
| --- | --- |
| 代理服务 | 安装、启动、停止、重启、状态和实时日志；systemd 自动启动 |
| Telemt 引擎 | Docker 镜像或 `mtproxyl-telemt` 二进制文件；版本列表、升级、回滚、重建和载体切换 |
| 用户与密钥 | 添加、删除、启停、旋转密钥、克隆、重命名、导入导出、代理链接、广告标签 |
| 用户限制 | 每用户 TCP 连接数、唯一 IP 数、流量配额、到期时间和历史 IP 保留策略 |
| MTProto 防护 | FakeTLS、SNI 策略、Zapret2、Smart/Classic SYN 限流、iOS Fix、By-MEKO 优化 |
| Selfmask | 真实网站伪装、PQ nginx、Let's Encrypt/自签名证书、网站模板和自定义 nginx 配置 |
| WEB Proxy | HTTPS 中承载 MTProto；WEB-only 或 MTProto+WEB；四种传输方式和 `tg://webproxy` 链接 |
| 网络控制 | 国家黑白名单、IP/CIDR 封锁、出站路由、SOCKS4/5、Shadowsocks 和 WARP |
| 可用性监控 | Globalping 外部探针、定时检查、阈值通知和 Telegram 机器人告警 |
| 观测与运维 | Prometheus 指标、连接/错误统计、持久化流量和 IP 历史、GeoIP、加密备份和迁移 |

## 系统要求

- Linux 服务器，建议 Debian 12/Ubuntu LTS，拥有 root 或可用的 `sudo`。
- 支持 x86_64 和 aarch64；Docker 模式需要 Docker，二进制模式不需要 Docker。
- 编译面板需要 Go 1.25+、Node.js 20+；使用已发布二进制安装时不需要工具链。
- 代理、API 和指标端口必须互不冲突；API 和指标默认只监听 localhost。
- Let's Encrypt 需要域名 A 记录和可访问的 80/443；自签名证书不需要域名解析。

## 安装与快速开始

```bash
wget -qO /tmp/mtproxyl-install.sh https://raw.githubusercontent.com/shiyi-log/MTProxyL/main/install.sh
sudo bash /tmp/mtproxyl-install.sh
mtproxyl
```

安装向导会配置运行模式、引擎载体、代理传输、FakeTLS/SNI、限流和可选组件。常用命令：

```bash
mtproxyl status          # 服务状态
mtproxyl secret link     # 所有代理链接
mtproxyl logs            # 实时日志
mtproxyl panel install   # 安装 Web 面板
```

无交互安装示例：

```bash
sudo bash install.sh install --mode manager --engine binary \
  --proxy-mode mtproto --port 443 --sni example.com
```

主要参数有 `--mode`、`--engine`、`--engine-version`、`--proxy-mode`、`--port`、`--api-port`、`--metrics-port`、`--host`、`--sni`、`--secret`、`--ad-tag`、`--selfmask`、`--web`、`--geoip`、`--block`、`--zapret2`、`--syn-limiter`、`--cpus` 和 `--memory`。完整列表使用 `mtproxyl install --help` 查看。

## Manager 与 Reanimator

**Manager** 拥有自己的 Telemt，负责生成配置、管理用户、维护 Docker/二进制服务、备份和升级。**Reanimator** 检测服务器已有的 Telemt，只精确修改目标配置并应用主机级修复，不整体覆盖第三方配置。目标不存在时可以安装官方 Telemt。Reanimator 不提供依赖配置所有权的完整备份、路由、专家和超级专家能力。

```bash
mtproxyl mode manager
mtproxyl mode reanimator remove
mtproxyl mode reanimator stop
mtproxyl mode reanimator keep
```

## 代理、用户和引擎

`mtproto` 是普通代理，`web` 是 WEB-only，`combined` 同时提供两种协议。WEB carrier 支持 `https`、`https-lanes`、`websocket`、`websocket-lanes`；布局支持 `shared` 和 `split`。

```bash
mtproxyl engine status
mtproxyl engine list
mtproxyl engine update
mtproxyl engine rollback
mtproxyl engine rebuild
mtproxyl engine backend binary|docker

mtproxyl secret add alice
mtproxyl secret remove alice
mtproxyl secret list
mtproxyl secret rotate alice
mtproxyl secret enable|disable alice
mtproxyl secret link alice
mtproxyl secret clone alice bob
mtproxyl secret rename alice bob
mtproxyl secret setlimits alice 100 5 10G 2026-12-31
mtproxyl secret adtag alice <32位hex>
```

限制包括最大 TCP 连接数、唯一 IP 数、流量配额和到期日期；空值或 `0` 表示不限制。累积流量和 IP 历史由 MTProxyL 持久化，不因引擎重启丢失。

## 配置、防护和伪装

```bash
mtproxyl settings list
mtproxyl settings set PROXY_PORT 443
mtproxyl expert list
mtproxyl expert set censorship mask_relay_max_bytes 5242880
mtproxyl expert clear all
mtproxyl superexpert status
mtproxyl superexpert on|off
```

Zapret2 通过 TCP 分片、校验和扰动和窗口控制绕过封锁；Smart By-MEKO 与 Classic 提供 SYN 限流，二者和 Zapret2 的活动规则互斥。Selfmask 提供网站模板、PQ nginx、证书申请和自定义 nginx 配置：

```bash
mtproxyl nft zapret2
mtproxyl nft zapret2-wscale
mtproxyl nft preset smart|classic
mtproxyl nft apply
mtproxyl nft status
mtproxyl selfmask setup
mtproxyl selfmask verify
mtproxyl selfmask apply
mtproxyl selfmask disable
mtproxyl pq-check example.com
```

## 国家/IP、路由和 WARP

支持国家黑名单/白名单、IPv4/IPv6 地址与 CIDR 封锁，动作可选 `drop` 或 `reject`。出站路由支持 direct、SOCKS4、SOCKS5 和 Shadowsocks，可设置权重与 scope。WARP 支持 socks、WireGuard interface、引擎 upstream 三种方式：

```bash
mtproxyl geoblock status
mtproxyl ipblock add 203.0.113.0/24
mtproxyl ipblock list
mtproxyl route list
mtproxyl route add proxy socks5://127.0.0.1:1080
mtproxyl warp status
mtproxyl warp on socks|iface|upstream
mtproxyl warp scan
mtproxyl warp off
```

## 监控、备份、迁移和机器人

Globalping 从外部探针验证地址、端口和 TLS 握手；它不等于本机端口检查。支持手动/定时检查、阈值和 token。备份支持普通或加密格式，迁移支持 dry-run、面板和机器人选择：

```bash
mtproxyl availability status
mtproxyl availability check
mtproxyl availability on|off
mtproxyl availability interval 30
mtproxyl availability token <token>
mtproxyl backup
mtproxyl backup --encrypt
mtproxyl restore file.tar.gz
mtproxyl migrate root@203.0.113.10 --dry-run

mtproxyl tgbot install
mtproxyl tgbot setup
mtproxyl tgbot status
mtproxyl tgbot admin-add 12345678
mtproxyl tgbot logs 100
mtproxyl tgbot start|stop|restart
```

## Web 面板

```bash
mtproxyl panel install
mtproxyl panel status
mtproxyl panel restart
mtproxyl panel password
mtproxyl panel cert
mtproxyl panel disable|enable
mtproxyl panel uninstall
```

面板页面包括仪表盘、俄罗斯可用性、用户、遥测、安全、上游与 DC、配置、更新、日志，以及 MTProxyL 集成页面：工作模式、代理设置、Selfmask、WEB Proxy、流量、限流与防护、国家/IP 封锁、WARP、备份、路由、专家参数、超级专家、维护、Telegram 机器人和扩展。详见 [mtproxyl-panel/README.md](mtproxyl-panel/README.md)。

## 卸载与安全边界

```bash
mtproxyl uninstall
mtproxyl panel uninstall
mtproxyl panel purge
```

卸载、恢复、切换引擎、重启和删除用户都会改变服务或数据，请先确认目标和备份。生产环境应使用 HTTPS、强密码，并将 API/指标限制在可信网络；不要公开 token、私钥、session、完整代理链接或加密备份口令。

原作者的俄文历史说明备份见 [README.ru.md](README.ru.md) 与 [CHANGELOG.ru.md](CHANGELOG.ru.md)。

## 原作者与项目维护

MTProxyL 由 **LiafanX** 创建并维护。本中文发行仓库位于 [github.com/shiyi-log/MTProxyL](https://github.com/shiyi-log/MTProxyL)，原项目主页为 [github.com/Liafanx/MTProxyL](https://github.com/Liafanx/MTProxyL)。本中文分支只补充界面和文档，不改变原项目的版权归属、MIT 许可证或上游组件许可证。

问题反馈、功能建议和代码贡献请提交到 GitHub 仓库的 Issues 或 Pull Requests。提交问题时请隐藏服务器地址、管理员凭据、Telegram token、私钥、完整代理链接和备份口令。

## 致谢

- [telemt/telemt](https://github.com/telemt/telemt)：提供 Rust Telemt 代理引擎和配置/API 基础。
- [Mekotofeuka/MTPR-FIX-By-MEKO](https://github.com/Mekotofeuka/MTPR-FIX-By-MEKO)：提供 Smart NFT 模式、TCP fingerprint 检测和系统优化思路。
- [amirotin/telemt_panel](https://github.com/amirotin/telemt_panel)：MTProxyL-Panel 的基础项目；面板的认证、二进制更新、WebSocket 日志、GeoIP 查询和 TOML 编辑器源自该项目，MTProxyL 专属功能在其上扩展。
- 感谢所有提交 Issue、Pull Request、测试反馈和部署经验的社区成员；具体贡献会在对应的提交记录和变更日志中注明。
