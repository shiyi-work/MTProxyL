# MTProxyL

> 中文文档：[README.md](README.md)。公开中文分支：`codex/online-zh`。

**MTProxyL** 是基于 **[telemt](https://github.com/telemt/telemt)** 引擎 (Rust) 的 Telegram MTProto 代理管理器。

以及现有代理的复苏。

一键安装。完全控制。

<p align="center">
  <img src="https://raw.githubusercontent.com/Liafanx/MTProxyL/main/mtproxyl.png" alt="MTProxyL" width="600">
</p>

---

## 导航

- [安装](#install)
- [快速启动](#quickstart)
- [引擎：Docker 或二进制](#engine-backend)
- [通过参数安装，不问任何问题](#install-args)
- [移动到另一台服务器](#migrate)
- [操作模式：管理者/复活者](#modes)
- [阻止 IP 地址](#blocking-ip-addresses)
- [为 FakeTLS 选择域名](#pq-warning)
- [WEB Proxy](#web-details)
- [他能做什么](#features)
- [基本 CLI 命令](#cli)
  - [代理](#cli-proxy)
  - [秘密（用户）](#cli-secrets)
  - [设置](#cli-settings)
  - [远程引擎](#cli-engine)
  - [专家模式](#cli-expert)
  - [NFT SYN Limiter](#cli-nft)
  - [Zapret2 MTProto fix](#cli-zapret2)
  - [WEB Proxy](#cli-web)
  - [Selfmask](#cli-selfmask)
  - [网页面板](#cli-panel)
  - [电报机器人](#cli-tgbot)
  - [PQ 检查](#cli-pqcheck)
  - [GeoIP](#cli-geoip)
  - [安全](#cli-security)
  - [监控](#cli-monitoring)
  - [备份和更新](#cli-backup)
  - [移动到另一台服务器](#cli-migrate)
  - [系统](#cli-system)
  - [调整（快速调整）](#cli-tune)
  - [Reanimator（模式/检测）](#cli-reanimator)
- [WEB 代理 - 更多详细信息](#web-details)
- [Zapret2 MTProto 修复 - 更多详细信息](#zapret2-details)
- [NFT SYN 限制器 - 更多详细信息](#nft-details)
- [NFT Smart By-MEKO - 更多详细信息](#nft-smart)
- [Selfmask - 更多详细信息](#selfmask-details)
- [来自俄罗斯的可用性](#availability)
- [通过 WARP 电报](#warp)
- [电报机器人](#tgbot)
- [网页面板 MTProxyL-Panel](#panel)
- [过时的 iOS 修复](#ios-fixes)
- [专家和超级专家模式 - 更多详细信息](#expert-details)
- [模块化架构](#architecture)
- [要求](#要求)
- [卸载](#uninstall)
- [谢谢]（#谢谢）
- [支持作者](#donate)

---

<a id="install"></a>

## 安装

```bash
wget -qO /tmp/mtproxyl-install.sh https://raw.githubusercontent.com/Liafanx/MTProxyL/main/install.sh && sudo bash /tmp/mtproxyl-install.sh && source ~/.bashrc
```

安装后，安装向导启动。
重新进入菜单：

```bash
mtproxyl
```

> **在具有 1 GB 内存且无交换区的服务器上**安装将提示您创建文件
> 1 GB 交换（默认情况下是）。没有它，码头工人，发动机，特别是装配
> 面板内存不足：内核杀死进程，安装看起来像
> 冷冻。单独管理：`mtproxyl swap status|on|off`。

> MTProxyL 以 root 身份运行。如果您以普通用户身份登录服务器，
> 安装程序创建别名 `mtproxyl` → `sudo mtproxyl` （在 `/etc/profile.d/` 和
> 在您的 `~/.bashrc` 中），因此不需要添加 `sudo` 。 `source ~/.bashrc`
> 在上面的命令中，立即应用别名，无需重新启动。 root 没有别名
> 已确定 - 团队已经直接工作。

> 首次安装时，该脚本首先提供 **Zapret2 MTProto 修复**（默认 Y）- 通过 TCP 操作绕过服务器。如果您拒绝，则提供 **NFT Smart By-MEKO** - iOS/Android 分离的推荐模式。

---

<a id="quickstart"></a>

## 快速开始

1. 1.运行安装：
   ```bash
   wget -qO /tmp/mtproxyl-install.sh https://raw.githubusercontent.com/Liafanx/MTProxyL/main/install.sh && sudo bash /tmp/mtproxyl-install.sh && source ~/.bashrc
   ```

2. 按照设置向导操作 - 选择 `仅 MTProto`、`仅 WEB` 或
`MTProto + WEB`，然后配置所选传输

3. 获取代理的链接（安装后显示）或：
   ```bash
   mtproxyl secret link
   ```

4. 打开 Telegram 中的链接 - 大功告成！

> 一个端口适用于**所有**客户端（iOS、Android、桌面）- 无需额外设置。

---

<a id="engine-backend"></a>

## 引擎：Docker 或二进制

在 **Manager** 模式下，MTProxyL 拥有 Telemt 引擎本身并可以持有它
有两种方式。选择模式后立即在安装向导中进行选择。

| | **Docker 镜像** *（默认）* | **MTProxyL-Telemt 二进制文件** |
| --- | --- | --- |
|放什么|容器 `mtproxyl`，网络 `host` | `/opt/mtproxyl/engine/mtproxyl-telemt` |
|控制什么？码头工人 |服务 `mtproxyl-telemt.service` |
|配置| `/opt/mtproxyl/mtproxy/config.toml` | `/opt/mtproxyl/mtproxy/telemt.toml` |
|日志 | `docker logs mtproxyl` | `journalctl -u mtproxyl-telemt` |
|需要 Docker |是的 | **不，它根本没有安装** |
|在干净的机器上安装 |几分钟 |秒|
| CPU 和内存限制 | `--cpus`，`--memory` |相同的 `--cpus`、`--memory` → `CPUQuota`、`MemoryMax` |

该图像是从 GHCR 中现成的。如果不存在，MTProxyL 会自行收集图像 -
不是通过编译，而是围绕发布的官方 musl 二进制文件，并使用 sha256 检查：
结果是 `scratch` 没有 shell 和包管理器，大约 7 MB，大约是
秒。从来源编译是最后的手段 - 它
需要几分钟时间并且需要 2 GB 内存。

该二进制文件取自 [telemtreleases](https://github.com/telemt/telemt/releases)：
自动检测架构和 libc（`x86_64`、`x86_64-v3`、
`aarch64`； `gnu` 或 `musl`），验证 sha256 校验和。默认
已安装最新版本，但您可以从列表中选择任何版本。该服务称为
`mtproxyl-telemt`，而不是 `telemt`：这样就不会与原始安装混淆
telemt，通过Reanimator模式修复。

其他一切都是一样的：菜单、设置、秘密、面板、电报机器人、
Zapret2 和限制器、Selfmask、备份、移动。仅启动的内容发生变化
引擎。

**在正在运行的安装上更改引擎** - 主菜单→“引擎”→
“切换到二进制”/“切换到 Docker 映像”，或使用以下命令：

```bash
mtproxyl 引擎后端二进制文件 # 从容器到二进制文件
mtproxyl 引擎后端 docker # 返回
```

保留端口、秘密和设置：配置在下重新生成
新名称，之前的持有者将被删除。当离开二进制文件时，建议
删除引擎镜像 - Docker 本身保留在系统中。

> 更新和降级版本的工作方式相同：`mtproxyl engine update <tag>`
> 和 `mtproxyl engine rollback`。二进制文件保留了附近的先前版本
> (`mtproxyl-telemt.prev`)，所以回滚不需要网络。

---

<a id="install-args"></a>

## 带参数安装，不问任何问题

安装向导一次就方便了。当代理地址被阻止并且您需要
紧急启动另一台机器，问题只会妨碍：参数已经
已知，则必须准确地重复它们。从版本1.5.2开始整个安装
你可以向经理提出争论——不会问任何问题。

```bash
wget -qO /tmp/mtproxyl-install.sh https://raw.githubusercontent.com/Liafanx/MTProxyL/main/install.sh
sudo bash /tmp/mtproxyl-install.sh -- \
  --mode manager --port 443 --host proxy.example.com --sni m.beboo.ru \
  --secret vpn:0123456789abcdef0123456789abcdef \
  --ad-tag 89abcdef0123456789abcdef01234567 \
  --zapret2 yes --selfmask proxy.example.com --selfmask-cert letsencrypt
```

`--` 之后的所有内容都转到命令 `mtproxyl install`。已经开启
在已安装的机器上，您可以直接调用它：

```bash
mtproxyl install --mode manager --port 443 --secret vpn:0123…ef --force
mtproxyl install --help # 完整的参数列表
```

### 你可以问什么

**模式**

|论证|价值观|​|默认|什么是 |
| --- | --- | --- | --- |
| `--mode` | `manager` | — |必需的。仅向管理器提供参数：复苏器的参数取自服务器本身。 |
| `--force` | — |关闭 |放置在现有安装的顶部。如果没有它，安装程序将拒绝修改已完成的副本。 |

**引擎**

|论证|价值观|​|默认|什么是 |
| --- | --- | --- | --- |
| `--engine` | `docker`、`binary` | `docker` |如何保存 telemt：systemd 下的容器或 `mtproxyl-telemt` 二进制文件。使用 `binary` Docker 根本没有安装。在不使用此参数的情况下重新安装 (`--force`) 时，先前的介质将保留。 |
| `--engine-version` | telemt 发布标签，例如 `3.5.5` |最后|二进制版本。仅对 `--engine binary` 有意义。 |

**代理人**

|论证|价值观|​|默认|什么是 |
| --- | --- | --- | --- |
| `--proxy-mode` | `mtproto`、`web`、`combined` | `mtproto` |常规 MTProto、仅 WEB 传输或两者兼而有之。交互式新安装提供 `web` 和 `combined`；保留 `mtproto` 是为了兼容性和参数设置。 |
| `--port` | 1–65535 | `443` |常规 MTProto 的端口。在 `web` 模式下，它被存储作为将来切换到 `combined` 的保留。 |
| `--metrics-port` | 1–65535 | 9090首免| Prometheus 端点，仅限本地主机。 |
| `--api-port` | 1–65535 | 9091首免|引擎的 REST API - Web 面板通过它工作。不得与代理和指标端口相同。 |
| `--host` |域或 IPv4 |您的公共地址 |在链接中放置什么内容 `tg://proxy?server=…`。在服务器之间传输域是有意义的，但 IP 不是：它与机器绑定在一起。 |
| `--sni` |域 | `autoscout24.ru` | FakeTLS 域：代理将握手伪装成这样。假证书的长度是根据该域的真实证书自动选择的。 |
| `--secret` | `<label>:32 hex` 或简称 `32 hex` |将生成一个 |用户秘密。关键是重复——多少次，就有多少用户。如果没有标签，用户的名称将为 `default`。标签：拉丁字母、数字、连字符、下划线。 |
| `--ad-tag` | 32 十六进制 |没有|频道的广告标签（代理赞助商）。 |
| `--mask` | `on`、`off` | `on` |流量屏蔽。 |
| `--sni-policy` | `mask`、`drop`、`accept`、`reject_handshake` | `mask` |如何处理其他人的 SNI：重定向到掩码后端、静默关闭、按原样跳过或响应 TLS 拒绝。 |
| `--cpus` | number，最多为机器核心数 |没有限制 | CPU 限制。对于容器，这是 `--cpus` docker，对于二进制文件，它是 `CPUQuota` 服务（一个核心 = 100%）。两者都不会接受超过核心的数量 - 安装将提前拒绝。 |
| `--memory` | `512m`、`1g` |没有限制 |内存限制：`--memory` 容器或 `MemoryMax` 服务。 |

**绕过封锁**

|论证|价值观|​|默认|什么是 |
| --- | --- | --- | --- |
| `--zapret2` | `yes`、`no` | `yes` | Zapret2 MTProto 修复 - TCP 数据包级别的服务器绕过。取代 SYN 限制器。 |
| `--syn-limiter` | `meko`、`classic`、`off` | `meko` | NFT SYN 限制器。仅当未设置 Zapret2 时才考虑。 |
| `--limiter-action` | `icmp`、`reject`、`drop` | `icmp` |在 `meko` 模式下如何处理超出限制的非 iOS 客户端。 |
| `--meko` | `yes`、`no` | `yes` | By-MEKO系统优化：TCP keepalive、BBR、队列。 |

**Selfmask**

|论证|价值观|​|默认|什么是 |
| --- | --- | --- | --- |
| `--selfmask` |域 |关闭 |启用 Selfmask：常规 MTProto 隐藏在该域上的真实网站后面。 WEB 不需要。 |
| `--selfmask-cert` | `letsencrypt`、`selfsigned` | `letsencrypt` |证书类型。 `letsencrypt` 需要此服务器上的域 A 记录，而 `selfsigned` 则不需要。 |
| `--selfmask-email` |邮件 |空 |有关证书过期的 Let's Encrypt 信件的地址。 **可选：** 如果没有它，证书也会以同样的方式颁发，只是没有提醒。 |
| `--selfmask-template` | `stub`、`filemanager`、`catrunner`、`mekorunner`、`index.html` 的 URL 或文件夹路径 | `stub` |在口罩网站上显示什么。 |
| `--selfmask-backend-port` | 1–65535 | `8444` |代理发送屏蔽请求的本地 nginx 端口。 |

**WEB Proxy**

|论证|价值观|​|默认|什么是 |
| --- | --- | --- | --- |
| `--web` | `yes`、`no` | `no` |启用网络。 `--proxy-mode web` 和 `combined` 自动启用它。 |
| `--web-domain` |域 | — |服务器上有 A 记录的公共域 WEB。强制，没有 `--selfmask`。 |
| `--web-carrier` | `https`、`https-lanes`、`websocket`、`websocket-lanes` | `websocket` |运输网络。 |
| `--web-layout` | `shared`、`split` | `shared` |合作社布局。在WEB-only中，nginx直接占用公共端口。 |
| `--web-port` | 1–65535 | `443` |用于 `split` 和仅限 WEB 的公共 WEB 端口。 WEB 客户端使用 443。
| `--web-secret-mode` | `plain`、`dd` | `dd` | WEB 链接中秘密的表示。 |

**补充**

|论证|价值观|​|默认|什么是 |
| --- | --- | --- | --- |
| `--geoip` | `yes`、`no` | `no` |在 IP 历史记录中为用户添加 GeoIP 数据库：国家、城市和 ASN。 |
| `--block` |逗号分隔列表 | — |块地址和子网：`--block 1.1.1.1/32,2.2.2.0/24`。 |
| `--block-file` |方式| — |同样的事情，但是使用文件中的列表；带有 `#` 的行是注释。 |
| `--block-action` | `drop`、`reject` | `drop` |遇到被阻止的怎么办：默默丢弃或拒绝。 |

> **安装程序分支和文件分支必须匹配。** 库列表
> 硬连线到 `install.sh` 本身，因此如果您从分支下载它，请指示相同
> 显式分支：`bash install.sh --branch dev -- …`。否则安装会出问题
> 404 位于尚未位于另一个分支中的文件上。

> 复苏器不提供参数：参数取自服务器本身 -
> 别人的目标有自己的配置、自己的端口和自己的引擎，并从外部设置它们
> 什么都没有。

> Let's Encrypt 的 Selfmask 需要 **此服务器** 的域 A 记录。如果她
> 还是看老机器，安装不会颁发证书，但是
> 会说一下：剩下的就安装好了，Selfmask稍后用命令完成
> `mtproxyl selfmask setup`。使用 `--selfmask-cert selfsigned` 不需要 A 记录。

---

<a id="migrate"></a>

## 转移到另一台服务器

使用参数设置可以消除问题，但您仍然需要参数
手工组装。 `mtproxyl migrate` 自己做：读取他自己的设置并
在新机器上获取一个副本 - 相同的端口、链接域、FakeTLS SNI，
具有限制和配额的秘密、广告标签、屏蔽、SNI 策略、
Zapret2 或 SYN 限制器、By-MEKO 优化、Selfmask、Web 面板和
电报机器人。只有一件事发生了变化——服务器地址。

```bash
mtproxyl migrate root@203.0.113.10 # 整个移动
mtproxyl migrate root@203.0.113.10:2222 # 如果 SSH 不在 22 上
mtproxyl migrate root@203.0.113.10 --dry-run # 显示将会发生什么
```

从菜单：**更新、备份和迁移 → 移动到另一台服务器**。

如果你无法从这里到达新服务器，还有一个**转移
参数**：MTProxyL 将从当前配置中组装一个现成的命令
安装，仍需在另一台计算机上复制并执行。任何
该项目可以被禁用或纠正；默认值取自配置。
仅当链接中的地址是域时才会传输：文字 IP 绑定到
旧机器，新服务器将自行确定。

> **先A记录，再移动。** Let's Encrypt证书颁发
> 安装时：域检查将转到 A 记录当前正在查找的位置。
> 当它在旧服务器上时，Selfmask 和 HTTPS 都无法在新服务器上工作
> 面板 - 其他所有东西都会移动，但这必须手动完成
> (`mtproxyl selfmask setup`, `mtproxyl panel cert <域名>`)。 MTProxyL 检查
> 开始工作前进行记录，说出他们现在所在的位置，并再次询问。
> 对于自签名证书 (`--selfmask-cert selfsigned`)，A 记录不
> 是必需的，并且顺序并不重要。

这是如何运作的：

1. 勾选通过SSH登录。 **仅通过密钥** - MTProxyL 密码不是
问而不留。如果另一面没有钥匙的话，建议
`ssh-copy-id`：你在其中输入密码，它不会去任何地方。如果钥匙
主机已更改（在同一主机上重新安装系统后经常发生）
地址），MTProxyL 显示新指纹并仅忘记旧密钥
征得您的同意 - 这不是默默进行的。
2. 2、提前检查新服务器：是否有root，系统是什么样的，是否不忙
是否有正确的端口，MTProxyL 是否已经安装在那里，它的地址是什么。
3. 系统会询问您是否转移面板和机器人 - 默认情况下是。
4. 域的 A 记录根据新机器的地址和所有命名的内容进行检查
将遇到未翻译的条目。
5. 显示“将发生什么”的摘要并要求确认。
6. 在新机器上，下载同一分支的安装程序并使用以下命令启动它
收集的参数 - 安装了软件包、docker、引擎、修复程序、自动运行。
然后验证容器确实已经上升。
7. `secrets.conf` 完整交付：限制、配额、截止日期和带参数的注释
无法传达。
8. 8.如果启用则显示超级专家模式配置，并开启该模式
新车。您可以随时将其关闭 - 文件不会被删除，
MTProxyL 从传输的设置返回其配置。
9. 面板与 `config.toml` 一起传输 - 登录名、密码哈希和 `jwt_secret`
保持不变，安装向导不会在新计算机上启动。如果
Selfmask 在新机器上已启动，面板收到证书并保持不变
在域上，而不是在裸 IP 上。该机器人使用相同的令牌和列表安装
管理员；如果 `api.telegram.org` 在新服务器上不可见，则跳过该机器人
——他仍然不会在那里赚钱。您可以使用标志提前回答
`--panel`/`--no-panel` 和 `--tgbot`/`--no-tgbot`。
10. 10.最后，建议删除旧服务器上的副本-默认为否：
首先检查新的。

移动**不**做什么：

- **不转换 A 记录。** 域是您的，DNS 是您的 - 您可以切换。再见录音
查看旧地址，链接指向那里，Selfmask 和 Let's Encrypt 到
新机器将不会颁发证书。
- **不在链接中传输文字 IP。** 如果包含链接设置
地址，而不是域，在新机器上将再次确定 - 链接将改变，
并且它们将不得不再次分发给客户。该域正在按原样移动。
- **不能容忍容器 CPU 和内存限制。** 选择它们是为了匹配旧的
machine：如果新机器的核心数较少，docker将拒绝启动容器
（“CPU 的范围是从 0.01 到 1.00”）。他们仍留在新车上。
空闲时，再次设置它们 - 菜单中的“设置”。
- **在复苏器模式下不起作用。** 目标是外星人：它的配置、引擎和
数据不是我们的，没有什么可复制的。
- **不传输地理封锁设置** - 在新计算机上重新设置它们。

> 两个具有相同秘密的代理和两个机器人令牌 - 奇怪的来源
> 症状。检查新副本后应立即关闭旧副本。

---

<a id="modes"></a>

## 操作模式：管理者/复活者

从 1.3.0 版本开始，MTProxyL 可以在两种模式下工作 - 选择发生在安装向导的第一步 (`mtproxyl install`)：

- **管理器** *（默认，以前的行为）* - MTProxyL 本身安装 telemt 引擎（来自 GHCR 的图像或从源代码构建），生成 `config.toml` 本身，管理机密/上游/备份及其自己的 Docker 容器。
- **仅限优化** - 对于那些有代理的人来说，复苏器的退化情况
你的：MTProto 的另一种实现（例如 teleproxy）或完全是另一种实现
服务。然后，MTProxyL 作为一组主机修复程序工作 - zapret2、SYN 限制器、
By-MEKO 优化、地理封锁、附加组件 - 并且不询问任何内容
配置，既不是关于域，也不是关于引擎端口。关于用户、链接和的要点
统计数据正在从菜单中消失：无处可取。安装时建议
复苏器，如果在服务器上未找到 telemt，并且稍后打开
“目标/模式”→“仅优化”；它在那里关闭。
- **Reanimator** - 它不是安装 MTProxyL，而是搜索服务器上已运行的 telemt 安装（第三方 Docker 容器、MTProxyMax、裸进程/系统单元 `telemt.service` 或只是一个配置文件），并对其应用相同的修复库：NFT SYN 限制器、Zapret2 MTProto 修复、iOS 修复、By-MEKO 优化和点调整 `config.toml` - 无需安装任何东西并且不会覆盖别人的整个配置。 **如果 telemt 根本不在服务器上，它将建议从官方存储库 [`telemt/telemt`](https://github.com/telemt/telemt)**（[更多](#modes)）安装原始版本。

随时切换模式——转换考虑状态
安装：从Reanimator到Manager，如果您还没有自己的telemt，请立即
提供安装向导；提供从经理到复活者的服务
停止/删除您的容器，使其不再保留目标端口。

不禁止在同一服务器上进行多个安装（例如，一个容器
8443 上的管理器和 443 上的系统 telemt) - 当端口繁忙时，主设备
显示谁在监听并允许您选择不同的端口或
有意识地继续。

```bash
mtproxyl mode # 当前模式
mtproxyl 模式 reanimator # 转到 Reanimator（需确认）
mtproxyl 模式管理器 # 转到管理器（需确认）
mtproxyl detector # 重新寻找目标 (Reanimator)
mtproxyl edit-config # 在编辑器中打开目标配置 (Reanimator)
mtproxyl install-telemt # 安装/更新原始 telemt (Reanimator)
mtproxyl uninstall-telemt # 删除 telemt：卸载或清除 (Reanimator)
```

如果服务器上根本没有 telemt - 没有进程，没有服务，没有二进制文件 -
没有什么需要修复的，MTProxyL 建议安装 **原始** telemt：
官方项目安装程序启动
（[`telemt/telemt`]（https://github.com/telemt/telemt），`install.sh`）原样，
有关语言、端口和 TLS 域的问题。优惠出现的时间
在 Reanimator 模式下安装，作为主菜单和菜单中的单独项目
“目标/模式”。安装后再次检测目标，端口
与其配置同步并提供超时调整。发布前
您可以选择 telemt 版本 - 版本列表每页显示 10 个，
默认是最新的。您可以使用相同的安装程序删除 telemt
（`uninstall` - 服务和二进制文件，`purge` - 以及配置和用户）。

安装程序仅管理 `telemt.service`：如果目标是 Docker 容器
第三方面板或者MTProxyMax，它不会更新它，而是在旁边单独放一个
服务。更新时，目标配置并未完全重写：仅
端口和 `tls_domain`，调整、`[server.api]` 和秘密仍然保留。

在安装程序运行之前会检查端口。案件分别处理时
该端口拥有自己的 MTProxyL 容器：它在主机网络上运行，因此
telemt 安装程序在 `ss` 中看到一个名为 `telemt` 的进程，认为该端口是它自己的，并且
继续安装 - 此后服务无法占用端口。 MTProxyL
将提出停止或删除容器或在安装程序中指定另一个容器
港口。

### Reanimator 模式中有什么可用

菜单和 CLI 适应模式：需要了解引擎/配置的项目，
隐藏，其余的则针对**目标**，而不是它们自己的容器。

|机会| Reanimator 中的工作原理 |
|-------------|---------------------------|
|启动/停止/重启 | `systemctl` 用于 `telemt.service`、`docker start/stop/restart` 用于容器、`mtproxymax` 用于 MTProxyMax |
|日志 | `journalctl -u telemt` 或 `docker logs` 目标 |
|代理链接 |来自 API 目标 `GET /v1/users`（仅限 IPv4 链接；ee 链接机密包含十六进制域，因此按原样获取链接）|
|流量、连接数、用户 |来自 API 目标 `/v1/users`（传输、连接、每个用户的唯一 IP） - 无需 Prometheus 指标即可工作，默认情况下在 telemt 中禁用这些指标 |
|引擎指标|来自 `metrics_listen`/`metrics_port` 目标，如果她把它们泄露出去；否则 MTProxyL 建议通过选择一个空闲端口在目标配置中启用它们 |
|诊断 |检查目标：控制方法、端口、配置、SNI 域、API、指标、应用的修复 |
|目标用户|编辑其配置；在重新启动之前，MTProxyL 检查 API 返回的内容和限制。它有效 - 目标应用了移动中的所有内容，并且跳过重新启动（连接没有中断）；没有成功或 API 处于静默状态 - 正常重启 |
|定点调谐| `tune set` 仅编辑目标配置中的指定键（带备份），而不覆盖整个文件 |
|编辑配置 | `edit-config` / 单独的主菜单项 - 在 `$EDITOR`/nano 中打开目标配置，进行备份并仅在文件实际更改时提供重新启动 |
|地理封锁、NFT、Zapret2、iOS 修复、By-MEKO |像往常一样 - 这是主机级别的，不需要配置的所有权 |
|远程通讯安装 |如果根本没有目标 - 启动官方安装程序 `telemt/telemt` (`mtproxyl install-telemt`)，然后重复检测和调整 |
|自我面具|存根在主机上引发，并且 `[censorship]` 目标（`tls_domain`、`mask_host`、`mask_port`、`unknown_sni_action`）逐点修补，只需一次确认和一次重新启动 |

隐藏（需要了解引擎/配置）：秘密、设置、Telemt 引擎、
专家模式、备份/迁移、上行路由和SNI策略。菜单项
每个模式都是连续编号的，因此 Reanimator 和 Manager 中的编号
不同 - 关注屏幕截图中的名称，而不是数字。

在第一次编辑别人的配置之前，MTProxyL 会在其中创建一个备份副本
`/opt/mtproxyl/backups/` 并打印路径。

> 必须启用目标API，否则链接和统计不可用：
> ```toml
> [server.api]
> enabled = true
> listen = "127.0.0.1:9091"
> ```
>

> 在管理器模式下，MTProxyL 将此部分写入其配置本身 - 端口
> 在安装过程中会被询问，并且可以在指标端口旁边的设置中进行更改。
> 显式指定`listen`：默认情况下telemt监听`0.0.0.0:9091`，即
> 如果没有这一行，引擎的 REST API 就可以从 Internet 访问。

---

<a id="pq-warning"></a>

## 阻止 IP 地址

您自己的不应到达服务器的地址和子网列表。规则
生活在 nftables 中，在两种模式下工作并且不依赖于引擎配置。

菜单：**安全和路由 → IP 地址阻止**。在网络面板中 -
同名的侧面菜单项。

```bash
mtproxyl 阻止 #enable
mtproxyl block add 203.0.113.0/24 扫描 # 地址或子网，注释可选
mtproxyl block del 203.0.113.0/24
mtproxyl block list
mtproxyl block action drop|reject
mtproxyl block attempts # 每个地址有多少次命中
mtproxyl block status
```

接受 IPv4 和 IPv6、任何掩码的单独地址和子网。 `drop` 默默地
丢弃数据包，`reject` 以 ICMP 拒绝响应。规则由服务提出
启动时 `mtproxyl-block`，因此它们会经历重新启动。他们工作直到
封装路由选择，同等保护Docker引擎和本地进程。

**命中计数器**显示每个数据包被退回的数据包和字节数
记录以及最后一次是什么时候。内核计数器在以下情况下重置
重新启动，因此累积的信息将单独保存到文件中。

### 按文件列出

该列表存储在 `/opt/mtproxyl/ipblock.list` 中并允许注释：

```
#扫描仪
1.1.1.1/32
2.2.2.0/24
#客户
3.3.3.3
```

转移到另一台服务器：

```bash
mtproxyl block export > list.txt
mtproxyl block import list.txt # 替换列表
mtproxyl block import list.txt append # 追加到当前，不重复
```

在面板中，“上传文件”和“下载列表”按钮执行相同的操作。
使用参数设置时，立即设置列表：`--block-file /root/list.txt`
或 `--block 1.1.1.1/32,2.2.2.0/24`。

---

## 为 FakeTLS 选择一个域

> **如果存根是由 MTProxyL 安装的** (**[Selfmask](#selfmask-details)**) - 支持
> 后量子密钥交换（X25519MLKEM768）由后端本身提供，
> 并且无需检查域名。这适用于两种类型的证书，
> 包括自签名。
>

> **仅其他人的域需要验证**，您在
> 手动`tls_domain`：如果此类域不支持PQ，iOS客户端可以
> 无法连接（无休止的“连接...”）。
>

> **如何检查：**
> - 内置实用程序：`mtproxyl pq-check your-domain.com`
> - 菜单：**附加组件 → 检查 PQ 域**
> - 或机器人：[@Sni_checker_bot](https://t.me/Sni_checker_bot)
>

> - 🟢 **服务器接受 X25519MLKEM768** - 域名合适
> - 🟡 **没有PQ，但密钥交换组不是X25519** - 可以使用
> - 🔴 **不支持 PQ + 密钥交换组 = X25519** - **iOS 将无法连接**
>

> 任何OpenSSL 3.5.0+都可以检查，包括系统一：是否是这样
> 版本，您无需安装任何东西。哪里较旧 - **附加组件 → [3] 安装
> PQ OpenSSL** 将从系统包中单独提供 MTProxyL 程序集。

---

<a id="features"></a>

## 他能做什么

### 代理管理
- 安装、启动、停止、重新启动
- Telemt 引擎 (Rust) 可供选择：**Docker 容器**（来自 GHCR 的现成镜像
或从源代码构建）或用于 systemd 的 **二进制 MTProxyL-Telemt**，
根本不需要 Docker - [更多](#engine-backend)
- 热重载配置而不中断连接
- 通过systemd自动启动

### 用户管理
- 添加/删除/轮换秘密
- 限制：最大。连接数、IP、流量配额、有效期
- 克隆、重命名、导出/导入（导入接受并导出自
菜单，以及秘密数据库文件本身）
- 还有 Telegram 的链接
- 累计流量和已连接 IP 的历史记录 - 引擎重启后仍可正常运行
和目标，两种模式均可用

### 远程通信引擎
- 可供选择的媒体：Docker 映像或二进制文件，可在实时安装时切换
- 查看所有版本、更新、回滚、从源重建

### 专家模式
- **所有** telemt `config.toml` 参数的目录以及描述和验证
- 参数应用于生成的配置之上

### Zapret2 MTProto 修复 *（v1.2.0 新增功能，推荐）*

通过主动操纵 TCP 数据包来绕过服务器：
- disorder + badsum + TCP window control
- 通过 `fwmark + ct mark` 通过 TCP 指纹绕过 iOS
- 使用公式 `wscale` 为特定服务器自动选择 `win ACK`
- 启用时替换 SYN 限制器
- 通过systemd自动启动，NFT表`ip MTProtoL`
- 菜单：`[7] → [2]` / CLI：`mtproxyl nft zapret2`

> 一个客户端无法连接，但其余客户端可以正常连接？最有可能的是他的
> 将您的旁路路由到 `nfqws` - [如何处理它](#zapret2-nfqws-client)。

### NFT SYN Limiter

**★ Smart By-MEKO** *（如果不使用 Zapret2 则推荐）*：
- 两种iOS检测方法：**TCP指纹**和TTL+长度
- iOS 和 Android/桌面的单独限制
- 动作选择：`icmp-host-unreachable` / `reject` / `drop`
- 一个端口供所有客户端使用

**经典** - 传统 SYN 限制器。

**By-MEKO 优化** - TCP keepalive、BBR、高级队列。

### Selfmask - 伪装成真实网站
- PQ nginx (nginx 1.28.3 + OpenSSL 3.5.7 静态链接)
- X25519MLKEM768，3个网站模板
- 两种类型的证书：**Let's Encrypt**（具有 A 记录的真实域名）或
**自签名**（任何域，包括不存在的域 - 不需要 A 记录和端口 80）
- 自定义 `nginx.conf` 用于其他站点和 TCP 路由 -
MTProxyL 检查它但不覆盖它

### WEB 代理 *（v1.6.0 中的新增功能）*
- 代理类型 **WEB**：常规 HTTPS 内的 MTProto
- 独立工作或与常规 MTProto 一起工作
- 自己建立网站，获得证书并维护公共域名；
您不需要为此启用 Selfmask
- 四种传输：`https`、`https-lanes`、`websocket`、`websocket-lanes`

### 安全
- 地理封锁、上游路由、SNI 策略、FakeTLS
- [阻止 IP 地址](#blocking-ip-addresses)：您自己的通过 nftables 的地址和子网列表
- [通过 WARP 路由到 Telegram](#warp)：适用于无法访问 Telegram 的服务器

### 监控和备份
- 持久流量、指标、加密备份、迁移
- 可选的 GeoIP 数据库：国家、城市和用户地址提供商
- 通过探测器的眼睛检查俄罗斯代理的可用性 - 在菜单、面板和电报机器人中
- [Telegram bot](#tgbot)：聊天中的控制按钮和出现问题时的通知

---

<a id="cli"></a>

## 基本 CLI 命令

<a id="cli-proxy"></a>

### 代理人

```bash
mtproxy start # 启动代理
mtproxyl stop # 停止代理
mtproxyl restart # 重新启动代理
mtproxyl status # 状态（文本）
mtproxyl status --json # 状态 (JSON)
mtproxyl messages # 流日志
```

<a id="cli-secrets"></a>

### 秘密（用户）

```bash
mtproxyl secret add alice # 添加用户
mtproxyl secret remove alice # 删除
mtproxyl secret list # 有流量的列表
mtproxyl secret rotate alice # 新密钥
mtproxyl secret enable alice # 启用
mtproxyl secret disable alice # 禁用
mtproxyl secret link alice # 链接 tg://（所有工作类型）
mtproxyl secret clone alice bob # 克隆
mtproxyl secret rename alice bob # 重命名
mtproxyl secret limits alice # 限制
mtproxyl secret setlimits alice 100 5 10G 2026-12-31
mtproxyl 秘密广告标签 alice 0123… # 自己的广告标签（32 十六进制）
mtproxyl 秘密广告标签 alice 删除 # ...并将其删除
```

来自 [@MTProxybot](https://t.me/MTProxybot) 的广告标签可以是通用的，
个人的。一般在设置中（`AD_TAG`，关键`ad_tag`部分
`[general]`）并影响每个人；个人是通过上面的命令设置的，点
用户菜单中的“广告标签”或用户卡中的字段
面板。它适合 `[access.user_ad_tags]` 并涵盖仅用于
该用户，而不接触其他人。它也适用于复苏室 - 那么
该部分被写入目标配置。仅当引擎打开时才会考虑它
`use_middle_proxy`.

一个用户可以有多个链接，并且它们都有效：engine
接受其配置的 `[general.modes]` 中包含的那些类型。启用后
使用屏蔽时，它只是 `ee` (TLS)，关闭它时，它也是 `dd` (安全)，并且在
您还可以在配置中启用 `classic`。 “Proxy Links”菜单，输出后
`secret add` 和 `secret link` 显示全部。终端中未绘制二维码 -
在一个狭窄的窗口中它会崩溃，并且链接会以文本形式复制；在电报机器人 QR 中
附带一张照片并保留在原处。
对于其他人的目标，链接是从其 API 中获取的 - 正是 telemt 中打印的链接
启动时登录。

<a id="cli-settings"></a>

### 设置

```bash
mtproxyl port 443 # 更改端口
mtproxyl ip auto # 重置 IP
mtproxyl domain cloudflare.com # FakeTLS 域名
mtproxyl mask-backend 127.0.0.1:8443   # Mask backend
mtproxyl sni-policy mask # SNI-policy: mask, drop,
                                       # accept, reject_handshake
mtproxyl config # 显示 config.toml
```

一个列表中的相同设置 - 具有当前值和输入验证。
这是面板在 **代理设置** 部分中显示和编辑的内容：

```bash
mtproxyl settings list # 所有设置及其值
mtproxyl settings list --json # 与机器可读相同
mtproxyl settings set PROXY_PORT 443 # 更改（检查值）
```

可用密钥：`PROXY_PORT`、`PROXY_DOMAIN`、`CUSTOM_IP`、`AD_TAG`、
`MASKING_ENABLED`, `MASKING_HOST`, `MASKING_PORT`, `UNKNOWN_SNI_ACTION`,
`PROXY_CONCURRENCY`, `FAKE_CERT_LEN`, `PROXY_PROTOCOL`, `PROXY_METRICS_PORT`,
`PROXY_API_PORT`, `BACKUP_RETENTION_DAYS`, `IP_HISTORY_LIMIT`,
`IP_HISTORY_INTERVAL`.

> `IP_HISTORY_LIMIT` - 每个用户在历史记录中存储多少个地址，
> 默认 200。减少会在下次更新时删除历史记录
> 用户列表。 `IP_HISTORY_INTERVAL` - 删除地址的频率
> 历史记录，分钟（默认 5，`0` - 不删除）。两者都工作
> 模式：它们不进入引擎配置。其余的只在Manager中
> （`BACKUP_RETENTION_DAYS` 在复苏器中毫无用处：没有任何东西可以支持其他人的目标）。

> `CUSTOM_IP` 是链接的地址，而不是引擎监听的地址。
> 在自动检测未命中的地方进行设置：NAT、多个
> 地址，域名而不是IP。指定的值属于 `public_host` 配置
> 引擎，并且配置会立即重新读取。如果网络内的域被解析为
> 私有地址，WEB单独确定外部`public_addr`且不改变
> 常规链接中的域名。

<a id="cli-engine"></a>

### 远程通信引擎

```bash
mtproxyl 引擎状态 # 媒体和当前版本
mtproxyl 引擎列表 # 所有版本
mtproxyl 引擎更新 # 更新
mtproxyl 引擎更新 3.4.24 # 到具体版本
mtproxyl 引擎回滚 # 回滚（将要求确认）
mtproxyl 引擎回滚 --yes # 无需询问即可回滚
mtproxyl 引擎回滚 3.4.24 # 到磁盘上已有的版本
mtproxyl 引擎版本 # 一个 JSON 中的版本和发布（使用面板）
mtproxyl 引擎重建 # 重建镜像/下载二进制文件
mtproxyl 引擎后端二进制文件 # 将引擎转换为二进制文件，无需 Docker
mtproxyl engine backend docker # 将引擎返回到容器中
```

> 二进制文件中的 `rollback` 从磁盘中获取以前的版本 - 它位于附近
> 与`mtproxyl-telemt.prev`一样，回滚不需要网络。

面板中也有同样的内容：**“更新”→“引擎版本”**。有一个清单
发布的 telemt 版本，每个版本都有一个安装按钮和回滚到版本
磁盘。更改版本会重新启动引擎 - 活动连接将被中断，
客户端将自行重新连接。

<a id="cli-expert"></a>

### 专家模式

```bash
mtproxyl expert set censorship mask_relay_max_bytes 5242880
mtproxyl expert set server client_mss tspu
mtproxyl expert set --raw <section> <key> <value> # 目录外参数
mtproxyl expert list
mtproxyl expert clear all
mtproxyl expert edit

mtproxyl superexpert status # 你自己的 config.toml 而不是生成的
mtproxyl superexpert on|off
mtproxyl superexpert edit
```

<a id="cli-nft"></a>

### NFT SYN Limiter

```bash
mtproxyl nft smart # 启用智能模式
mtproxyl nft preset smart # 具有默认参数的智能
mtproxyl nft preset classic   # Classic: 1/second burst 1
mtproxyl nft apply # 应用规则
mtproxyl nft remove # 删除规则
mtproxyl nft 服务 # Systemd-service
mtproxyl nft drop # 规则计数器（实时）
mtproxyl nft 额外添加 8443 # 添加。规则
mtproxyl nft status # 状态（--json 用于机器输出）
```

**限制器的参数、iOS 修复和 Zapret2** 无需交互式菜单即可设置 -
写入时带校验的25个值。网络面板的工作原理如下：

```bash
mtproxyl nft settable # 具有当前值的参数列表（JSON）

mtproxyl nft set NFT_IOS_RATE 20/second
mtproxyl nft set NFT_OTHER_RATE 54/minute
mtproxyl nft set NFT_IOS_DETECT fingerprint   # fingerprint|ttl
mtproxyl nft set IOS_KA_TIME 45
mtproxyl nft set ZAPRET2_SPLIT_LEN 400

mtproxyl nft apply # 重新应用规则（经典）
mtproxyl nft smart # 重新应用规则（智能）
```

保存参数不会更改内核规则 - 它们需要重新应用，就像
在菜单上。

<a id="cli-zapret2"></a>

### Zapret2 MTProto fix

```bash
mtproxyl nft zapret2 # 安装/重新安装
mtproxyl nft zapret2-stop # 停止
mtproxyl nft zapret2-rm # 删除
mtproxyl nft zapret2-wscale # 检查 wscale / win ACK
```

<a id="cli-web"></a>

### WEB Proxy

```bash
mtproxyl web status # 状态以及阻止其打开的原因
mtproxyl web enable # 启用
mtproxyl web disable # 禁用
mtproxyl web 模式 web # 仅 WEB，不带常规 MTProto
mtproxyl web mode combined    # MTProto + WEB
mtproxyl 网页链接 # 链接 tg://webproxy
mtproxyl websync # 将 WEB 配置文件与用户列表结合起来
mtproxyl web nginx-config on|off|edit|show|test
mtproxyl web nginx-config write < nginx.conf
mtproxyl web set WEB_DECOY_SOURCE mekorunner
mtproxyl web set KEY VALUE # 更改参数
mtproxyl web settable # 参数列表 (JSON)
mtproxyl web json # JSON 中的状态
```

<a id="cli-selfmask"></a>

### Selfmask

```bash
mtproxyl selfmask status # 状态（--json 用于机器输出）
mtproxyl selfmask setup # 通过向导配置（交互式）
mtproxyl selfmask verify # 验证
mtproxyl selfmask panel-cert # 给出 web panel 证书
mtproxyl selfmask disable # 禁用
mtproxyl selfmask 菜单 # 打开菜单

mtproxyl selfmask nginx-config on # 创建工作 nginx.conf 的副本并启用
mtproxyl selfmask nginx-config off # 恢复自动生成
mtproxyl selfmask nginx-config edit # 使用 nginx -t check 进行编辑
mtproxyl selfmask nginx-config show # 显示文件
mtproxyl selfmask nginx-config test # 检查文件
mtproxyl selfmask nginx-config write < nginx.conf
```

**无需向导** - 参数单独设置并在一个中应用
团队。这就是 Web 面板的工作方式，您也可以通过脚本对其进行配置：

```bash
mtproxyl selfmask settable # 具有当前值的参数列表（JSON）

mtproxyl selfmask set SELFMASK_DOMAIN example.com
mtproxyl selfmask set SELFMASK_CERT_MODE selfsigned      # letsencrypt|selfsigned
mtproxyl selfmask set SELFMASK_SITE_SOURCE mekorunner # 内置模板、URL 或文件夹路径
mtproxyl selfmask set SELFMASK_CERT_EMAIL admin@example.com
mtproxyl selfmask set SELFMASK_NGINX_BACKEND_PORT 8444
mtproxyl selfmask set SELFMASK_AUTO_RENEW true

mtproxyl selfmask apply # 部署站点并颁发证书
```

写入时检查值：域名、电子邮件、端口和模板必须是
正确，否则命令将失败。

<a id="cli-pqcheck"></a>

### PQ 检查

```bash
mtproxyl pq-check # 当前 SNI 域
mtproxyl pq-check cloudflare.com # 任何域名
mtproxyl pq-check example.com:8443 # 在非标准端口上
```

<a id="cli-geoip"></a>

### GeoIP

可选数据库：没有它一切都可以工作，只有用户地址
显示的内容没有国家、城市和提供商。

```bash
mtproxyl geoip install # 下载 GeoLite2 数据库（城市 + ASN）
mtproxyl geoip 状态 # 状态
mtproxyl geoip 删除 # 删除
```

数据库放置在 `/var/lib/GeoIP/` 中 - 读取数据库的标准路径
网页面板。来源 - 镜像 [P3TERX/GeoLite.mmdb](https://github.com/P3TERX/GeoLite.mmdb)
（数据来自 MaxMind GeoLite2，已获得 CC BY-SA 4.0 许可）。如果数据库已经在系统中
包（`geoipupdate`，`geoip-database`），你不需要安装任何东西 - 它
会自行捕捉。

该命令不依赖于模式：数据库位于系统范围目录中，而不是
代理配置，因此它在 Manager 和 Reanimator 中的工作方式相同。

<a id="cli-security"></a>

### 安全

```bash
mtproxyl geoblock add ir # 将一个国家添加到所选列表中
mtproxyl geoblock remove ir # 从列表中删除一个国家
mtproxyl geoblock 模式白名单 # 仅允许选定的国家/地区
mtproxyl geoblock mode blacklist # 阻止选定的国家/地区
mtproxyl geoblock list # 国家列表和规则状态
mtproxyl geoblock reapply # 手动重新申请
mtproxyl upstream list # 上游路由
mtproxyl upstream add warp socks5 127.0.0.1:40000
```

参数 `upstream add`：`<名称> <类型> <地址> [登录名] [密码] [权重]
[界面] [区域]`. 类型 — `direct`、`socks5`、`socks4`、`shadowsocks`：

```bash
# 通过特定接口直接输出
mtproxyl upstream add eth1 direct "" "" "" 10 eth1

# SOCKS4：协议中没有密码，登录到user_id
mtproxyl upstream add s4 socks4 10.0.0.8:1080 telemt

# Shadowsocks：方法和密码已经在其中，而不是 ss-URL。
# 仅当 ME 关闭时才有效：
#   mtproxyl expert set general use_middle_proxy false
mtproxyl upstream add ss shadowsocks 'ss://2022-blake3-aes-256-gcm:PASSWORD@10.0.0.1:8388'

# 仅针对标记为我或 fetch 的请求进行路由
mtproxyl upstream add tagged socks5 10.0.0.9:1080 "" "" 20 "" me,fetch
```

**权重** — 0..65535，在其中随机选择的流量份额
路线。 **范围** (`scopes`) - 以逗号分隔的标签：请求是通过范围发出的
仅通过带有此标记的路由，以及没有范围的请求 - 仅通过路由
有一个空白区域。因此，必须保留至少一条启用的路由
没有区域，否则正常流量将无处可去 - CLI 关于此
警告。

在 `blacklist` 模式下，选定国家/地区的范围将被阻止。处于模式中
`whitelist` 允许选择的国家，但其余地址无法到达
公共代理端口。添加国家前可以选择模式：为空时
列表中不限制流量，添加第一个规则后启用
允许的国家。环回 (`127.0.0.0/8`) 和 RFC1918 专用网络 (`10/8`,
在此模式下自动允许 `172.16/12`、`192.168/16`)，因此
本地服务和内部地址不会被阻止。切换不影响
SSH 和其他服务。

规则位于 `iptables`/`ipset` 中，服务 `mtproxyl-geoblock.service` 中
重新启动后恢复它们。 `geoblock list` 显示列表，
模式、规则和服务的状态。在 WEB `split` 布局中，阻塞覆盖
常规代理端口和公共WEB端口。当您更改端口时，打开或
当您关闭时，WEB 规则会自动传输。包括保存的范围
到备份和迁移中，因此您无需访问 ipdeny.com 即可进行恢复。

<a id="cli-monitoring"></a>

### 监控

```bash
mtproxyl 流量 # 用户流量
mtproxyl Traffic --json # 与本机格式相同（使用面板）
mtproxy 连接 # 活动连接
mtproxyl 指标 # 引擎指标
mtproxylmetrics live 5 # 实时指标
mtproxyl messages # 流日志
mtproxyl 健康 # 诊断
mtproxyl info # 服务器信息
mtproxyl stats # 磁盘上累积了什么
```

无需触摸设置和用户-菜单即可重置累积数据
**“日志与流量”→“重置累计”**，在页面卡片面板中
航站楼内的“交通”：

```bash
mtproxyl stats 重置所有 # 流量和 IP 历史记录
mtproxyl stats 重置流量 # 仅流量计数器
mtproxyl stats Reset ips # 仅地址历史记录
mtproxyl stats Reset orphans # 仅来自已删除用户的数据
mtproxyl stats Reset user Ivan # 一次一个用户的所有内容
```

> 重置首先合并当前指标增量，然后重置基数 - 否则
> 引擎的第一次轮询将返回累积的金额。

使用 `mtproxyl-ip-history.timer` 计时器通过快照更新 IP 历史记录
（默认情况下每 5 分钟一次）。以前，仅在此时记录地址
请求用户列表 - 即在面板打开时以及两次访问之间
迷路了：引擎无法让它们停留太久。控制 - 菜单
**“日志和流量”→“IP 历史记录”**（两种模式下；也可用于
停止发动机）或命令：

```bash
mtproxyl ip-history status # 时间表、记录数、每个用户的限制
mtproxyl ip-historylush # 立即删除地址
mtproxyl ip-history off # 关闭快照 (IP_HISTORY_INTERVAL=0)
mtproxyl ip-history on # 启用返回
```

```bash
mtproxyl dc # Telegram 数据中心：RTT、作者、覆盖范围
mtproxyl dc status --json # 机器格式相同（面板、机器人）
mtproxyl dc 阈值 80 # 覆盖阈值, % - 低于该阈值机器人将通知
mtproxyl swap status # 内存和交换文件
mtproxyl swap on # 创建并启用 1 GB 交换
mtproxyl swap off # 关闭并删除/swapfile

mtproxyl dc 阈值关闭 # 无警告：表存在，无警报
                              # 从菜单：附加组件 → Telegram 数据中心

mtproxyl 可用性状态 # 最新判决、目标、配额、阈值
mtproxyl 可用性检查 # 立即检查
mtproxyl availability details # 带有探测器列表的判决（JSON）
mtproxyl 可用性 on|off # 预定检查
mtproxyl Availability Interval 30 # 检查周期，1..1440 分钟
mtproxyl availability token X # Globalping Token（--clear 以删除）
```

`traffic --json` 在其响应中有两个标志来确定数字的含义：

- `directional` — 流量是否分为传入和传出。处于模式中
经理并具有可用的目标指标 - 是；目标API只返回通用的
量，则 `in`/`out` 为零，且体积位于 `total`。
- `persistent` - 发动机重新启动后数字是否仍然存在。自己积累的基础
只有经理才有；读取另一个目标的计数器，其中
随之重置。

`source` 字段告诉数据从哪里获取：`db`（管理器基础），
`metrics`（Prometheus 目标）、`api`（HTTP API 目标）或 `none`。

字段 `unique_ips` - 当前连接了多少个不同的地址：每个
用户自己的和一般的`totals`。这是唯一一个永远不变的数字
取自引擎的REST API，无论我们工作在什么模式：Prometheus
不计算唯一地址。如果 API 不可用，则 JSON 将包含零，并且
菜单 - “不适用”。

<a id="cli-backup"></a>

### 备份和更新

```bash
mtproxyl backup # 创建备份
mtproxyl backup --encrypt # 加密备份
mtproxyl 恢复 file.tar.gz # 恢复
mtproxyl update # 更新 MTProxyL
mtproxyl update --no-restart # 相同，但不返回菜单
mtproxyl update-check # 是否有新版本（JSON，无需root）
```

`update-check` 打印 `{"current","latest","update_available","branch",
“release_url”，“错误”}`。无法访问 github - 不是命令错误：已安装
版本仍然已知，`error` 字段指示失败。这支球队
使用该面板显示有关新版本的通知。

<a id="cli-panel"></a>

### 网页面板

```bash
mtproxyl panel status # 面板状态
mtproxyl panel install # 安装/重新安装
mtproxyl panel update # 更新到最新版本，无需确认
mtproxyl panel restart # 重启
mtproxyl panel disable # 关闭而不删除（从自动运行中删除）
mtproxyl panel enable # 启用返回
mtproxyl panel password # 更改管理员密码
mtproxyl panel cert # 颁发 Let's Encrypt 证书
mtproxyl panel grant # 重新发出当前命令的 sudo 权限
mtproxyl panel uninstall # 删除
```

`panel cert [domain] [email]`可以在80端口繁忙时颁发证书：
如果 Selfmask 存根正在工作，则通过其 Webroot 检查域并
没有必要阻止任何事情；否则端口 80 持有者停止在
释放时间并跑回来。证书作为副本发送给专家组
文件，并且 `acme_domain` 和 `self_signed` 已从其配置中删除。

电子邮件是可选的：只有有关到期、发布和发布的电子邮件才需要该电子邮件。
自动续订没有任何影响。将其留空 - 该帐户将在没有地址的情况下注册。

`panel install` 做同样的事情。在面板上颁发自己的证书
需要一个自由端口 80 - 在开始时和每次续订时 - 并且
安装程序只能命名占用的端口。现在安装后或
重新安装 MTProxyL 查看它是如何结束的：面板是否仍然打开
自签名证书或在端口繁忙时等待`acme_domain`，
建议立即颁发证书，方式与`panel cert`相同。
没有触及有意识地选择自签名证书 - 提出问题，
仅当在安装过程中命名了域时。

---

<a id="cli-tgbot"></a>

### 电报机器人

```bash
mtproxyl tgbot status # 状态、管理员、日志
mtproxyl tgbot install # 安装/重新安装
mtproxyl tgbot 设置 # 再次设置令牌和管理员
mtproxyl tgbot start|stop|restart
mtproxyl tgbot logs 100 # 服务日志
mtproxyl tgbot admin-add 12345678
mtproxyl tgbot admin-rm 12345678
mtproxyl tgbot update # 上传机器人代码
mtproxyl tgbot uninstall # 卸载
```

有关更多详细信息，请参阅 [Telegram 机器人](#tgbot) 部分。

---

<a id="cli-migrate"></a>

### 转移到另一台服务器

```bash
mtproxyl migrate root@203.0.113.10 # 复制到新机器上
mtproxyl migrate root@203.0.113.10:2222 # SSH 不在 22 上
mtproxyl migrate root@203.0.113.10 --dry-run # 显示和不显示
mtproxyl migrate root@203.0.113.10 --no-panel --no-tgbot
mtproxyl migrate --help
```

仅在管理员模式下，只能通过按键进入。更多详细信息 - [移动到另一台服务器](#migrate)。

---

<a id="cli-system"></a>

### 系统

```bash
mtproxyl install # 安装向导
mtproxyl install --mode manager --port 443 --secret vpn:0123…ef
                              # 带参数安装，不问任何问题
mtproxyl install --help # 安装参数列表
mtproxyl 菜单 # 交互式菜单
mtproxyl uninstall # 完全删除
mtproxyl 版本 # 版本
mtproxyl 帮助 # 帮助
```

<a id="cli-tune"></a>

### 调音（快速调音）

```bash
mtproxyl tune list
mtproxyl tune set tg_connect 30
mtproxyl tune clear all
```

<a id="cli-reanimator"></a>

### 复活者（模式/检测）

```bash
mtproxyl mode # 当前模式（manager|reanimator）
mtproxyl mode manager # 切换到 Manager
mtproxyl mode reanimator #切换到Reanimator（会询问容器）
mtproxyl 模式 reanimator 删除 # ...并立即删除您的容器
mtproxyl 模式再生器停止 # ...停止，但离开
mtproxyl 模式 reanimator keep # ...请勿触摸（端口将保持繁忙）
mtproxyl detector #（重新）检测现有的 telemt 安装
mtproxyl edit-config # 在 $EDITOR/nano 中打开目标配置 + 建议重新启动
mtproxyl install-telemt # 官方 telemt 安装程序：安装/更新、版本选择
mtproxyl uninstall-telemt # 官方 telemt 安装程序：卸载/清除
mtproxyl target-config show # 显示整个目标配置
mtproxyl target-config write # 替换目标配置（来自标准输入的文本）
mtproxyl target-config write --restart # ...并立即重新启动目标
```

`target-config` 仅在 Reanimator 模式下工作 - 使用其引擎的配置
由 `mtproxyl superexpert` 控制。目标的配置属于其自身（位于
systemd-installation 是目录 750 中的 `telemt:telemt`)，因此面板读取并
通过此命令写入：它检查文本是否仍然与配置相似
telemt，制作备份副本并保存所有者的权利。

---

<a id="web-details"></a>

## WEB 代理 - 更多详细信息

从 telemt 3.5.1 开始，引擎可以支持 **WEB** 代理类型：
MTProto 在常规 HTTPS 或 WebSocket 内传输。 MTProxyL 提出了这个
模式与一个命令 - `mtproxyl web enable`。在新的管理器安装上
主人立即提供三种运输：

- **仅限 MTProto** - 不带 WEB 的常规代理，不需要 WEB 域和网站。
- **仅限 WEB** - 配置不包含通常的 MTProto 监听器； nginx 接受
HTTPS转443，传给引擎的WEB监听器进行环回。
- **MTProto + WEB** - 常规 `tg://proxy` 和 WEB 链接有效。

对于WEB站点，向导提供了内置模板，直接文件URL
`index.html` 或服务器上包含已完成站点的文件夹的绝对路径。
在“仅 WEB”模式下，不会询问常规链接的单独地址：
所需的 WEB 域就足够了。 MTProto 限制器被跳过并且
By-MEKO 系统的优化单独提供。

所选车辆在主菜单、面板和机器人中可见。你可以切换它
通过 WEB 代理菜单或使用 `mtproxyl web mode web|combined` 命令。在
仅限 WEB 您无法关闭 WEB：首先您需要返回到 `combined`。

### 合作社布局

TLS 引擎不会终止 - 公共端口由 nginx 持有。如何划分端口，
选择 `WEB_LAYOUT`。

**`shared` - 一端口二用（默认）。** nginx 监听 `PROXY_PORT`，
解析 SNI 并路由流量：

```
客户：443
  └─ nginx, ssl_preread
├─ SNI = Web 域 → TLS + HTTP/2 → 引擎侦听器 Transport="web"
└─ 其他一切 → 环回上的 FakeTLS 侦听器引擎
```

两个分支都带有 PROXY 协议，因此引擎可以看到真实的客户端地址，
不是环回。 FakeTLS 的工作方式与以前完全相同：未知的 SNI 策略和
伪装不会改变。您需要带有 `stream` 和 `ssl_preread` 的 nginx。

**`split` - 每个都有自己的端口。** nginx 监听 `WEB_PUBLIC_PORT` (443) 和
只涉及WEB，引擎直接保持在`PROXY_PORT`：

```
客户端：443 → nginx → 引擎侦听器 Transport="web"
client:2053 → FakeTLS 侦听器引擎，无中介
```

这里不需要 `ssl_preread`，常规代理没有额外的跃点，但是 **zapret2 和
SYN限制器被代理端口过滤，完全不影响WEB**。域名位于
这些可能是一致的：端口不同，没有什么可混淆的。

当 `PROXY_PORT` 更改时，zapret2 和 SYN 限制器规则将移动到新端口
你自己。地理封锁会同时自动放置在两个公共端口上
当WEB打开或关闭时重建。

### 你需要什么

- **您的域具有此服务器的 A 记录。** 在启用之前进行检查。布局中
`shared` 它必须与屏蔽域不同：
FakeTLS 客户端将其域名准确发送到 SNI，匹配后会将其引导至 nginx
而不是引擎。默认子域是 `web.<Selfmask 域名>`。
像 DuckDNS 这样的免费服务，这样的子域可以自行解析，一个单独的
不需要A记录；您需要将其添加到您的 DNS。
- **Selfmask是可选的。** WEB独立部署所选站点，
接收 WEB 域的 Let's Encrypt 证书并安装 nginx。如果
启用S​​elfmask，复用其网站和证书，WEB域名为
如有必要，将其添加到单独 SAN 的证书中。自签名
Selfmask证书不适合WEB：WEB客户端检查信任链。

您不能替换其他人的域名，这不是 MTProxyL 的限制。 FakeTLS 绕过
以别人的名义，因为客户端不检查那里的证书。 WEB客户端行走
常规 HTTPS 并像浏览器一样检查它 - 这意味着您需要一个真正的证书，
但它只发生在您拥有的域上。

如果域名取自免费的子域名服务，请注意：Let's Encrypt 考虑
注册域名的配额。对于 `duckdns.org` 和其他人
[公共后缀列表](https://publicsuffix.org/list/) 你的名字就是它本身
注册域名，配额就是你的。对于不在列表中的服务，每个人都使用配额
立即联系他的客户，即使你没有释放一个客户，也会遭到拒绝
证书。它被用它自己的域来对待。
- **引擎 3.5.1 或更高版本。** 较旧的引擎将默默地忽略 WEB 密钥。
- **来自一个目录的存根站点。** 引擎在启动时收集它的快照并
成功重新加载配置后，它会返回在它们之间添加的文件
为 404，直到下一次快照更新。
它不会在内部将 `/section/` 这样的地址带到 `index.html` 中，因此其中的链接
存根必须指向整个文件。域名上的 nginx 屏蔽了这些
没有任何限制，区别是“一个域的整个页面，
否则，不行。”内置简单的自定义模板，只需一个
CSS 或 JavaScript 的内联块 MTProxyL 转换为单独的可读块
引擎文件：严格的内容安全策略 WEB 禁止内联代码。
具有多个内联块的复杂站点需要单独的本地块
`.css`/`.js` 文件。下次生成配置时，已部署的权限
内置模板会自动更正。
- **每个用户的配置文件。** 默认情况下，引擎允许 32 个配置文件
(`web.limits.max_profiles`) 并且数量很大根本无法启动。 MTProxyL
提高限制本身，幅度为 32 的倍数；应用表 `[web.limits]`
只能通过重新启动，所以此时发动机重新启动，而不是
即时重新读取配置。
- **带有流和 ssl_preread 的 nginx ** - 仅适用于 `shared` 联合模式。
在仅 WEB 和 `split` 中，nginx 直接接受 WEB。更新：
  `mtproxyl selfmask pq-nginx`.
- **IPv6 是可选的。** 在纯 IPv4 VPS 上，nginx 仅接收
IPv4 监听器；这在 `split` 和 `shared` 中的工作原理相同。
- **用于 WEB 的端口 443。** 客户端仅访问该端口，该端口不包含在链接中
写道。

所有这些都会在开机前检查，`mtproxyl web status` 显示什么不是
足够的。如果引擎或nginx没有启动，激活本身会回滚并返回
代理到公共端口。

### 链接

```
tg://webproxy?server=web.example.com&secret=dd0123456789abcdef0123456789abcdef
```

链接中没有端口。 WEB 在此仅接受秘密 `plain` 和 `dd` - `ee`
不支持模式，因此同一用户有 FakeTLS 链接
带有`ee`，WEB链接带有`dd`。

该秘密完全指定了客户端能力，因此**两个用户
配置文件引擎不会给出相同的秘密**。 MTProxyL 离开第一个，
他让其余的事情通过，并在他的状态下谈论它。

### 运输

|承运人 |何时服用 |
| --- | --- |
| `websocket` | **默认。** 最稳定的选项，所有线程使用一个 WebSocket，与 zapret2 一起使用 |
| `websocket-lanes` |每个线程都有单独的套接字，也适用于 zapret2 |
| `https-lanes` |线程互不阻塞，前面需要HTTP/2 |
| `https` |最大兼容性，序列化流 |

### 通过参数设置

WEB 与其他所有内容一起安装，不需要单独的 pass：

```bash
mtproxyl install --mode manager --port 443 \
  --selfmask proxy.example.com --selfmask-cert letsencrypt \
  --web yes --web-layout shared --web-carrier websocket
```

在`split`布局中，单独设置WEB端口：

```bash
  --web yes --web-layout split --web-port 443 --port 2053
```

`--web` 需要 `--selfmask`：从那里获取域、证书和存根。
移动命令生成器（`更新 → 导出参数`）添加按键
WEB本身，因此在新服务器上它将与其他服务器一起上升。

### 专家参数

专家目录包含引擎的所有四个表 - `web`、`web.limits`、
`web.timeouts` 和 `web.debug`。它们也在 TUI 中选择：**专家模式 →
部分选择**。

```bash
mtproxyl expert set web.timeouts long_poll_secs 30
mtproxyl expert set web.limits max_sessions_per_ip 32
mtproxyl expert set web.limits max_profiles 200
mtproxyl expert set web carriers websocket-lanes,https
```

`max_profiles` MTProxyL 根据用户数量自行选择；在这里给出
这个值更重要，如果它低于它们的数字，预检会提前告诉你
打开，而不是发动机拒绝启动。

他们的热重载标记是诚实的：`web.timeouts` 和 `web.debug` 用于
飞，整个表`web.limits`属于该进程，需要重新启动
引擎。

### Zapret2 和 WEB 不是朋友

Zapret2 将 TCP 窗口固定在 SYN+ACK 和空 ACK 上 - 即之前
ClientHello 将会到来，SNI 将变得众所周知。 **您不能按域排除 WEB
原则**，并且 https 运营商的速度明显下降。

**`websocket-lanes` 正常地在 zapret2 中幸存下来** - 这就是他坚持下去的原因
默认。升级后，每个线程有一个长套接字，而不是一个线程
简短的请求，并在握手时夹紧窗口在最初的几秒钟内就得到了回报。
SYN 限制器也不会打扰他。

MTProxyL 警告仅显示问题所在：运营商
来自 `https` 系列、`shared` 布局和有源 zapret2。共有三个出口——
转到`websocket-lanes`，采用`split`布局（过滤器将转到端口
proxy）或用 SYN 限制器替换 zapret2。

### 面板和机器人

在 Web 面板中，“WEB 代理”部分显示状态、布局、端口以及内容
干扰包含，提供参数编辑器和链接。用户有一个链接
`tg://webproxy` 站在其他人旁边。 Telegram 机器人将其连同
常规链接、按钮和文本。在总体布局中，常规链接接收
配置的域或公共 IPv4，而不是专用侦听器的地址。

### 复活者模式

目标所有者拥有那里的配置，因此 MTProxyL 不包含任何内容 - 他
从目标配置中读取 `[web]` 并帮助获取链接：`mtproxyl web status`
将显示域名和配置文件，`mtproxyl web links` 将通过以下方式收集 `tg://webproxy`
目标的秘密。

WEB 配置文件不会与用户一起启动引擎 - 编辑配置时不会启动引擎，
不是通过 `/v1/users`， - 如果没有 `tg://webproxy` 配置文件，它对一个人不起作用。
`mtproxyl secret add` 和 `secret remove` 保持配置文件和用户配对
你自己。对于那些想念我们的人，有 `mtproxyl web sync`：它添加了个人资料
丢失并删除那些用户不再存在的用户 - 孤立的配置文件使得
目标配置无效。 Web 面板在创建或
通过引擎 API 删除用户。

### 诊断

`mtproxyl web set WEB_DEBUG true` 包括页面 `/web-status`
引擎 API 侦听器：请求、标头、计时和会话事件。

---

<a id="zapret2-details"></a>

## Zapret2 MTProto 修复 - 更多详细信息

> v1.2.0 中的新增功能。针对主动阻止的服务器的建议解决方法。
> 无需管理器手动安装 - [zapret2.md](zapret2.md)。

### 它是如何工作的

|步骤|描述 |
|-----|---------|
| 1 |在 SYN+ACK 中，声明窗口 `1400` 而不是真正的窗口（数十 KB），`ack0` 被记住 |
| 2 |客户端无法发送整个 ClientHello：Linux 内核发送大约一半到广告窗口 - 大约 700 字节 |
| 3 |第一个数据包根据 `400` 进行切割：第一部分（400）保持原样，第二部分（300）带有**损坏的校验和**，第三部分结果为空；原件已被丢弃|
| 4 |对于 DPI，流在损坏的部分中断 - 它无法收集 ClientHello |
| 5 |客户端将其余的 ClientHello 发送到被夹紧的窗口 `10`，脚本计算进度 `delta = th_ack − ack0` |
| 6 |当 `delta ≥ 1400` 时，连接被释放并标记为 `fwmark` - 流量继续，无需干预 |

[zapret2.md](zapret2.md) 中包含调试输出示例的详细分析。

### iOS bypass

iOS 客户端由 TCP SYN 指纹识别并通过 `fwmark` 进行标记 - 它们无需操作窗口即可通过。

### 内核参数

安装并重启设置`net.ipv4.tcp_tw_reuse = 1`-文件
`/etc/sysctl.d/99-mtproxyl-zapret2.conf`加现场申请。没有他
NAT 后面的客户端（广播为其提供了最近释放的端口）接收
对 SYN 的响应是 ACK 并挂起直到超时。删除时返回之前的值
zapret2，具体设置了什么可以在安装日志中看到。

### 检查 wscale

真实 TCP 窗口 = `win_ACK × 2^wscale`。必须 **< 1400 字节**。该脚本会自动检查这一点：

|缩放| 2^w 尺度 |赢得确认|真实的窗户|
|--------|----------|---------|---------------|
| 7 | 128 | 128 10 | 10 1280 字节 ✓ |
| 9 | 512 | 512 2 | 1024 字节 ✓ |
| 11 | 11 2048 | 2048 — |不可能✗ |

在 `wscale ≥ 11`（64 MB+ 缓冲区）中，任何 `win ACK` 都不可能进行拆分，并且
检查建议应用缓冲区优化 - `/etc/sysctl.d/99-mtproxyl-wscale.conf`
`rmem_max`/`wmem_max` 16 MB。这给出了 `wscale = 9`，然后是 `win ACK`
自动选择（2 → 窗口 1024 字节）。

应用后，将重新检查这些值。如果没有改变，则已设置
`sysctl.d` 读取的文件晚于我们的文件 - 检查将命名该文件。
该优惠在安装、重新安装和诊断期间出现；什么时候
优化已启用，这在 Zapret2 菜单标题中有所说明。

### 管理

```bash
mtproxyl # 菜单 → [7] → [2]
mtproxyl nft zapret2 # CLI: 安装
mtproxyl nft zapret2-wscale # 检查 wscale
```

### 附加端口

除了代理端口之外，zapret2 还可以附加到任意数量的端口和范围 -
菜单 `[7] → [2] → 设置 → 附加端口`，格式 `8443,9000-9100`。代理端口
代替他自己。在 `--filter-tcp` 中，列表用逗号分隔，在 NFT 规则中 -
匿名集。

### 规则范围

同一菜单中的三个设置（以及面板中的“限制器和保护”部分 → Zapret2）
指定什么样的流量将进入队列。

**主端口** (`ZAPRET2_PORT`) 默认情况下从代理配置中获取。
如果客户端来到不同的端口，则设置您自己的端口 - 转发、平衡器、
自己的DNAT。空值返回配置中的端口。

**按 IP 过滤** (`ZAPRET2_FILTER_IP`) 将 `ip saddr`/`ip daddr` 添加到规则中，
并且队列仅接收来自该地址的流量，而不是经过同一地址的所有流量
港口。默认启用：地址是在安装过程中从表中确定的
路由 - 正是出现在数据包标头中的路由。 NAT后面是私有的
服务器地址，而不是从外部可见的地址；那里公开
你无法替代——规则永远不会匹配。仅接受 IPv4：
该域将不适合 nft 规则，并且整个表将不会被应用。 `off` 关闭
过滤器，`auto` 再次确定地址 - 如果地址已更改，则很有用。

**传递队列** (`ZAPRET2_EXCLUDE_IFACES`) - 流量通过的接口
不处理：用空格分隔的列表，可以使用 `*`。需要在代理旁边的位置
VPN 工作原理：隧道 `awg*`、`wg*`、`tun*` 在同一端口上承载其他人的 HTTPS
443，并且 desync 与我们的网站一起破坏了它 - 网站每隔一段时间就会打开，但是
Telegram 无法在隧道中连接。如果服务器上存在这样的接口，
安装程序会自行找到它们并安装**正是那些找到的**（`awg0`，而不是
mask `awg*`)：该掩码也会影响稍后出现的隧道。在菜单上
`auto` 再次找到当前的，`std` 放了一个广泛的 `awg* wg* tun*` 集合，
`off` 删除所有内容。规则 `accept` 在链条中优先
`prerouting`/`postrouting`，在规则之前有一个队列。

```bash
mtproxyl nft set ZAPRET2_PORT 8443
mtproxyl nft set ZAPRET2_FILTER_IP 10.0.0.5
mtproxyl nft set ZAPRET2_EXCLUDE_IFACES "wg* tun*"
mtproxyl nft zapret2-start # 重新应用规则
```

<a id="zapret2-nfqws-client"></a>

### 带有 nfqws 的家庭路由器后面的客户端无法连接

看起来像代理失败的单独案例：一个用户
没有连接，其他一切正常。原因不在服务器上-在其上
路由器（Keenetic、OpenWrt、Padavan 等）有自己的方法来绕过阻塞
相同的`nfqws`。它从 TCP 报文段组装 ClientHello 来解析 SNI，
并且 zapret2 故意发送这个 ClientHello 并带有损坏的校验和 -
客户端 `nfqws` 无法组装它并破坏与其自身的连接
双方。两个帮助中的任何一个，都是在路由器上完成的：

- 添加 `nfqws` **`--reasm-disable=tls_client_hello`** 启动参数 -
ClientHello 程序集关闭并且断断续续的流程通过。
- 输入代理伪装的域（与 FakeTLS SNI 中相同）
**例外** `nfqws` - 那么路由器在这个地址之前根本不会干扰。

第二个选项更精确：绕过路由器继续对所有内容起作用
其余的部分。检查您的猜测的最简单方法是暂时禁用路由器上的旁路
完全 - 如果代理立即开始工作，那就是问题所在。

### Docker bridge

如果目标（Reanimator 模式）位于具有桥接网络的 Docker 中，流量就会流向它
通过 `forward`，而不是通过 `prerouting`/`postrouting` 主机 - 规则
用于链`forward`。有两个过滤选项：

|战略|规则|当 |
|-----------|---------|-------|
| `simple` *（默认）* |仅通过端口，无 `ip daddr/saddr` |更可靠，无需观察者|
| `precise` |进一步缩小到IP容器|更准确地说； watcher 已安装，因为重新创建时容器 IP 发生变化 |

该选择是在安装过程中提供的，并且可以稍后在 zapret2 设置中更改。

**如果目标位于容器中而我们没有看到它。** 该定义根据
到您的容器以及跨 Telemt 容器；外国代理客户端（MTG 和类似）
没有命中它，规则就会通过流量进入主机链。链
可以手动设置：**“Zapret2 设置”→“NFT 链”** - `авто`、`хост`
或 `forward`。相同的命令：

```bash
mtproxyl nft set ZAPRET2_HOOK Forward # 容器中的目标
mtproxyl nft set ZAPRET2_HOOK host # 主机本身的代理
mtproxyl nft set ZAPRET2_HOOK auto # 和之前一样，根据判断结果
```

**桥接网络中的 API 目标。** 常见的抱怨：配置包含 `[server.api]
enabled = true`，并且 MTProxyL 写入“API 没有响应”。原因是
容器内部的`listen = "127.0.0.1:9091"`是容器本身的循环，并且
您无法通过任何端口从主机到达那里。用以下两种方法之一进行治疗：

- 将API绑定到所有容器地址并允许docker网络为白色
list - MTProxyL 本身将转到容器地址：

  ```toml
  [server.api]
  enabled = true
  listen = "0.0.0.0:9091"
  whitelist = ["127.0.0.0/8", "172.16.0.0/12", "10.0.0.0/8"]
  ```

这不会向外部开放任何内容：容器端口只能由主机访问，而
未通过 `-p` 发布。但他们最常忘记 `whitelist` - 与
默认列出 (`127.0.0.0/8`) 引擎在之后拒绝请求
连接，因为它们来自 docker 网络地址；
- 或将端口发布到主机环回：`-p 127.0.0.1:9091:9091`。那么地址
仍然是通常的 `127.0.0.1` 并且在重新创建容器时不会改变 -
这样对于面板来说比较方便；它的`telemt.url`被写在config中。

诊断（`mtproxyl health`、流量屏幕、链接菜单）显示此信息
当它看到桥中的目标和不可访问的 API 时，会解析自身。

**用于授权的目标 API。** 如果在目标配置中指定了 `auth_header`，则引擎
等待 `Authorization` 标头中的此值，如果没有它，则以 `401` 响应：

```toml
[server.api]
enabled = true
auth_header = "Bearer TOKEN"
```

该值取自目标配置；它不需要在任何地方单独指定。什么时候
目标拒绝授权，诊断显示“目标需要
授权（401）”而不是“API 未响应”。

### NFT表

```
table ip MTProtoL {
chain predefrag # 输出 -401: 跳过标记 + notrack
    chain output      # route mangle: ct mark set
    chain postrouting # srcnat+1: ct mark accept + queue
    chain prerouting  # mangle: ct mark accept + queue
}
```

---

<a id="nft-details"></a>

## NFT SYN 限制器 - 更多细节

> 如果 **Zapret2 修复** 不适合或不可用，请使用。

MTProxyL 支持两种模式：**Smart By-MEKO** 和 **Classic**。

### 经典模式

对传入 SYN 数据包的传统限制。标准选项是 1/秒突发 1，或您自己的速率/突发值。

---

<a id="nft-smart"></a>

## ★ NFT Smart By-MEKO - 更多详情

> 受到项目 [MTPROTO-FIX-By-MEKO](https://github.com/Mekotofeuka/MTPR-FIX-By-MEKO) 的启发

iOS 通过以下两种方法之一确定：
- **TCP 指纹** *（推荐）* - 通过 TCP SYN 有效负载
- **TTL+长度** *（已过时）* — `ip ttl < 65` + `meta length 64`

|参数|默认|描述 |
|----------|-------------|----------|
| iOS 评分 | 15/秒 | iOS 的 SYN 限制 |
| iOS 爆发 | 30| iOS 版爆发 |
| iOS 限制 |已禁用 | iOS访问无限制|
|其他价格 | 54/分钟 | Android/桌面的 SYN 限制 |
|其他爆裂| 1 |为其他而爆发|
|其他行动| icmp 主机不可达 |超过时采取行动 |
| iOS 检测 |指纹| iOS检测方法|

---

<a id="selfmask-details"></a>

## Selfmask - 伪装成真实网站

Selfmask 将代理服务器变成其自己域上的成熟 HTTPS 网站。

该插头由MTProxyL本身解除，因此支持PQ混合（X25519MLKEM768）
提供后台，无需检查域名。只需要 PQ 检查
如果您使用 FakeTLS 的 **外国** 域 - 有一个菜单用于此
**添加 → 对 PQ** 或机器人 `@Sni_checker_bot` 进行域检查。

### 它是如何工作的

```
Telegram 客户端 → telemt:443 (MTProto)
浏览器/扫描仪 → telemt:443 → 掩码 → PQ nginx 127.0.0.1:8444 → 您的网站
```

### 证书类型

|模式|何时选择 |要求|
|-------|----------------|------------|
| `letsencrypt` |有一个真实的域名指向该服务器 | A-write + 空闲端口 80 (ACME) |
| `selfsigned` |没有域名或不存在/外国 |什么都没有：没有 DNS，没有端口 80 |

在`selfsigned`模式下，为任何指定的证书颁发有效期为10年的证书
域，不使用80端口（不需要ACME和http→https重定向），但系统
端口 80 上的 nginx/panel 未受影响。存根仅通过 SNI 发送至
mask-backend，因此域不会在“外部”打开 - 这是预期的行为。

### 安装了什么

|组件|路径|描述 |
|-----------|------|----------|
| PQ nginx | `/opt/mtproxyl-nginx/sbin/nginx` | nginx 1.28.3 + OpenSSL 3.5.7（静态）|
| PQ OpenSSL | `/opt/mtproxyl-nginx/bin/openssl` |对于 PQ 检查 |
|标准配置| `/opt/mtproxyl-nginx/conf/nginx.conf` |自动生成|
|用户配置 | `/opt/mtproxyl/nginx-custom.conf` |一旦启用，就属于用户 |
|网站 | `/var/www/mtproxyl-selfmask/` | HTML 存根或模板 |
|证书（LE）| `/etc/letsencrypt/live/<域名>/` |Let's Encrypt（自动续订）|
|证书（自签名）| `/opt/mtproxyl-nginx/selfsigned/<域名>/` |自签名，10 年 |
|服务 | `mtproxyl-pq-nginx.service` |系统单元 |

### 自定义 nginx.conf

如果您需要同一 nginx、Xray、AdGuard Home 或您自己的其他站点
TCP 路由，在 WEB Proxy 或 Selfmask 菜单中启用用户配置
或使用命令 `mtproxyl selfmask nginx-config on`。当您第一次打开文件时
由当前工作配置的副本创建。此后，MTProxyL 不再
在切换和应用 Selfmask/WEB 代理设置时更改它。

仅在成功 `nginx -t` 后才会从 TUI 和面板进行保存；如果
服务未启动，返回文件的先前版本。更改域名时，
端口、证书或WEB布局，必须更新相应的行
手动创建用户文件。关闭模式返回自动
生成，但文件本身将被保存以供下次包含。他进入
定期和加密备份、导出并移动到另一台服务器。
如果配置包含`stream`块，并且系统nginx没有所需的模块，
检查会自动安装并从 MTProxyL 选择 nginx。

### 网站模板

|模板|描述 |
|--------|----------|
|简单存根 | “该网站暂时无法访问” |
|文件管理器 |登录表单（始终为“无效数据”）|
|猫跑者 |小游戏：猫跳过仙人掌|
| MEKO 跑步者 | MEKO全屏小游戏；在纵向模式下，轨道位于手指区域上方 |
|您的网址 |任何 `index.html` 链接 |
|您的服务器网站 |带有 `index.html` 的文件夹路径 - 完全复制 |

对于那些已经在磁盘上拥有该站点的人来说，最后一个选项是：指定
`/var/www/some.name.ru`（或 `index.html` 本身的路径 - 让我们采用它的文件夹），以及
内容将被复制到存根目录，其中包含所有样式、脚本和
图片。没有必要提高分配。立即检查路径 - 如果不存在
或者里面没有`index.html`，师傅会告诉你的，不插插头。

该 URL 仅下载 `index.html` 本身，没有关联的文件。对于一个网站
单独的 CSS、JavaScript 或图像，使用文件夹：WEB 仅提供
目录的本地快照，不会加载原始目录中缺少的资源
服务器。一个简单的 CSS 和 JavaScript 内联块将被移动到本地
自动归档；对于多个块，请提前准备文件。

> 在面板中，在 WEB 代理或 Selfmask 参数中选择源。小路
> 面板看到的内容与终端相同，但该站点的 `/tmp` 是一个不好的地方：其
> 清理系统。将站点保留在 `/var/www`。

---

<a id="availability"></a>

## 来自俄罗斯的可用性

回答服务器无法询问自身的问题：“它们是否到达
我的用户？探针的公共网络 **Globalping** 执行
与来自俄罗斯居民（眼球）网络的代理端口进行 HTTPS 握手 -
精确地来自订阅者过滤操作的地方，而不是来自数据中心
无论国家/地区封锁如何，服务器都会响应探测。成功是
收到的 TLS 证书，与 Telegram 客户端相同的握手，而不是
只是一个开放的 TCP 端口：响应但中断会话的端口
在中间，它也是这样被抓住的。

该检查是使用对 Globalping API 的定期传出请求进行的 - 设置为
服务器不需要任何东西。在两种模式下均可工作。

菜单：**添加→从俄罗斯供货**。菜单的结果是相同的，
[网络面板](#panel) 和 [telegram bot](#tgbot) - MTProxyL 自己认为，
计时器 `mtproxyl-availability.timer`，因此即使关闭时也会进行检查
浏览器，并且机器人已关闭。

```bash
mtproxyl availability status # 判决、目标、配额、阈值
mtproxyl availability check # 立即检查（每分钟不超过一次）
# 预定检查的 mtproxyl 可用性
mtproxyl availability on # 启用定时检查
mtproxyl availability off # 仅手动
mtproxyl availability interval # 当前周期和下次检查时间
mtproxyl availability interval 30 # 每 30 分钟检查一次
mtproxyl availability token <token> # 配额 250 → 每小时 500 个积分
```

**检查周期。** `mtproxyl availability interval <minutes>`，从 1 到 1440。
该值被硬编码到定时器单元中，因此该命令立即覆盖它并
显示新时期的贷款成本。没有争论——只是
显示当前周期和下次检查的时间。可用相同值
如设置 `AVAILABILITY_INTERVAL` 和菜单项 **附加组件 →
来自俄罗斯的可用性 → 检查间隔**。

|设置|默认|什么是 |
|---|---|---|
| `AVAILABILITY_ENABLED` | `true` |预定检查。手动始终有效 |
| `AVAILABILITY_INTERVAL` | `15` |检查周期、分钟。室外 - `availability interval` |
| `AVAILABILITY_PROBES` | `20` |用于测试的探针，最多 50 |
| `AVAILABILITY_THRESHOLD` | `50` |低于此百分比，机器人将发送警告 |
| `AVAILABILITY_HOST` |空 |检查地址；空 - 由其自身定义 |
| `AVAILABILITY_PORT` |空 |测试端口；空-代理端口|
| `AVAILABILITY_SNI` |空 | SNI；空 - FakeTLS 域名 |

默认地址取如下：Selfmask 域，如果存根被引发，否则
附加链接 `CUSTOM_IP`，否则为外部服务器地址。放
当服务器定义自己的方式与客户端看到的方式不同时，手动是必要的：
NAT、多个地址、代理前的 CDN。

**配额** Globalping每小时释放250积分，1个探针-1个积分；
来自 [dash.globalping.io](https://dash.globalping.io/) 的免费代币筹集
限制最多 500 个。默认值（每 15 分钟 20 个探测）为 80
每小时学分，其余的留给人工检查。 MTProxyL 认为
花费了滑动小时并且没有订购支票，这不是其余的
适合；如果该限制是由服务本身宣布的，响应为 429，则其字词更重要 - 最多
检查并未在他指定的时间进行。令牌存储在单独的文件中
`/opt/mtproxyl/availability/token` 的权限为 600，但不在 `settings.conf` 中，
全世界都在阅读。

<a id="warp"></a>

## 通过 WARP 发送电报

对于无法使用 Telegram 服务器的服务器。至 Cloudflare WARP 隧道
**并非所有服务器流量都离开，而只有 Telegram 子网**：客户端到来
仍然是直接到代理，返回路径没有改变。规则存在于
内核，因此它可以在所有三种模式下工作 - 经理自己的远程远程管理、其他人的远程远程远程管理
“仅优化”中的目标是复苏器和第三方代理。

端点 Cloudflare 正在寻找 [warpscout](https://github.com/vernette/warpscout)：
他向每个候选人提出一条真正的隧道并询问他在哪里
出来了。二进制文件是从原始项目的发行版中下载的，如果是
不可用或不了解必要的密钥 - 来自我们的组件，这是一种资产
MTProxyL 的发布。

```bash
mtproxyl warp status # 状态、退出、服务、数据包计数器
袜子上的 mtproxyl 扭曲 # 选项 A：SOCKS5 warpscout + redsocks
mtproxyl warp on iface # 选项 B：WireGuard 接口
mtproxyl 在上游进行扭曲 # 选项 C：socks5-upstream 引擎，无规则
mtproxyl warp off # 关闭，返回向前运动
mtproxyl warp scan # 侦察：找到最佳端点
mtproxyl 扭曲位置 DE,NL # 在哪里退出（清晰 - 延迟方面最好）
mtproxyl warp 端点 A:PORT # 修复地址（清除 - 通过侦察搜索）
mtproxyl warp proto awg|wg|masque
mtproxyl warp 提示 # 添加到其他人目标的配置中的内容（选项 C）
mtproxyl warp reapply # 更新子网列表和规则
```

菜单：**安全和路由 → 通过 WARP 发送电报**。在面板中 -
“通过 WARP 电报”部分。启用的路线在主菜单中显示为一条线。

### 选择哪个选项

**选项 A - SOCKS5 曲速侦察兵 + 红袜。** 隧道将曲速侦察兵本身提升到
用户空间，内核与它无关。可以混淆（`awg`，
`masque`) - 常规 WireGuard 被签名切断的地方
握手。陷阱：只有一条隧道，没有备用节点 - 中断后
systemd 获取服务并再次查找端点，这需要一两分钟；在道中
redsocks冗余进程；仅封装 TCP（对于 MTProto 来说足够了）。

**选项 B - WireGuard + 策略路由接口。** 常规 wg 隧道
kernel，通过标签选择路由。它会自行重新连接，没有不必要的过程。
陷阱：只有纯 WireGuard - 它被签名阻止，
根本不会握手；您需要内核模块 `wireguard` 和 `wireguard-tools`。

**选项C - 引擎配置中的socks5-upstream。** 内核中根本没有规则：
warpscout 拾取 SOCKS5，telemt 使用自己的记录对其进行检查。
在管理器模式下，MTProxyL自己编写路由；从别人的
为了复苏器的目的，他抬起隧道并输入要添加到其配置中的内容
（`mtproxyl warp hint` 会随时显示这一点），并且如果目标位于 docker 桥中
— 用网关地址代替循环并用规则关闭端口。水下
石头：**全部**透过袜子消失
传出引擎流量，包括从本地加载 TLS 元数据
掩码后端，在隧道内无法访问 - MTProxyL 返回它本身
到单独区域的直接路线（`censorship.tls_fetch_scope` 加
`direct`-与此区域的路线）。

MTProxyL 建议在 WARP 和
在 `warp off` 处重新打开：引擎发送一个没有区域的请求到任何
没有区域的路线，按重量选择 - 左边 `direct` 会带走一部分
通过隧道的连接。

### 处理器价格

选项A和C中，不是内核加密，而是用户中的`warpscout`
空间，并且**所有**代理流量都经过它，而不是服务流量
请求。 Xeon E5-2699 v4 @ 2.20GHz 上的测量：

|路径| 100 MB |速度​​| CPU 时间 |
|------|--------|----------|------------------------|
|直接| 0.55 秒 | 〜1.6 Gbps | 0.26 秒（整个主机）|
|通过 `warpscout socks` (awg) | 2.8 秒 | 〜300 Mbps | 3.83 s（进程本身）|

粗略 - 每 100 Mbit/s 大约半个核心，速度上限不变
成一个核心。选项 B 加密核心，但不包括该板。有多少个处理器
在您的服务器上使用了隧道，显示 `mtproxyl warp status`。

更简单：加载的服务器和工作组通行证 - 采取 B. 您的远程通讯和流量
一点-C；复苏者的外星人目标、外国代理或仅工具 - B，以及
如果侦察没有找到实时端点（这意味着 wg 被签名切断）- A.

### 中间代理不适用于 WARP

双方从代理的地址**和端口**获取ME握手密钥
来到电报。 WARP 输出是 Cloudflare 的通用 CGNAT：它会更改端口，甚至
连接到连接的地址。通过三种方式进行测试：

- 启用ME后，数据中心的覆盖范围降至零并且不会上升；
- 将输出地址替换为 `middle_proxy_nat_ip` 没有帮助 - 端口是外国的；
- 根据发动机手册进行配置（`direct`-从`bind_addresses`到地址的上游
隧道加一个单独的路由表，其中STUN反射
变得具有绑定意识）也不会引发编写器：几分钟后
反射看到三个不同的 Cloudflare 输出地址
  (`104.28.163.194`, `104.28.219.140`, `104.28.251.139`).

也就是说，重点不在于设置，而在于 WARP 输出的本质：常量
它没有“地址：端口”匹配。 ME 需要一个保存它的输出
- 你的服务器有一个公共地址（SOCKS5，它诚实地给出了 `BND.ADDR`，
或使用端口保留 SNAT 到它的隧道）。

因此，当引擎启用WARP时，MTProxyL拒绝启用WARP
`use_middle_proxy`，并建议切换为直接路由
（在管理器模式下 - 本身，在复苏器中 - 它将显示配置中要修复的内容
目标）。价格 - 广告标签（赞助商渠道）不再有效：它
只生活在 ME 模式下。如果 Telegram 已经不可用，也没有什么可失去的：
如果不与数据中心通信，标签仍然无法工作。

### 哪里下车

默认情况下，采用延迟最低的实时端点。第二个选项 -
设置位置：两个字母的国家/地区代码（`DE`、`NL`、`FI`、`SE`、`TR`）或
Cloudflare 节点代码共有三个，按机场代码（`FRA`、`AMS`、`HEL`、`ARN`）。
用逗号分隔，可以混合使用：`DE,AMS`。列表越窄，出现这种情况的可能性就越大
根本不存在生命终点。

Telegram 子网取自官方列表
`https://core.telegram.org/resources/cidr.txt`；如果它不可用（并且它不可用
这正是需要所有这些的地方），使用内置的。更新 -
`mtproxyl warp reapply`.

该路线实际上有效可以从两件事看出： Cloudflare 的答案
`cdn-cgi/trace` 确认了 `warp=on`，nft 计数器显示了多少
发往 Telegram 的数据包进入隧道。开机后与数据中心通信
通过 `mtproxyl dc` 命令检查。

---

<a id="tgbot"></a>

## 电报机器人

直接在 Telegram 中管理代理按钮。该机器人是同一 CLI 的包装器：
它所做的一切都是通过与菜单中相同的 `mtproxyl` 命令完成的。

首次安装时提供（默认“否”-需要令牌）并且随时提供
主菜单中的时刻：项目**“Telegram bot”**。从那里设置
更新和删除。

```bash
mtproxyl tgbot install # 安装或重新安装
mtproxyl tgbot setup # 再次设置令牌和管理员
mtproxyl tgbot status # 状态和最后的日志行
mtproxyl tgbot admin-add 12345678
mtproxyl tgbot logs 100
mtproxyl tgbot uninstall
```

### 安装需要什么

1. **Token.** 在 Telegram 中，打开 **@BotFather**，发送 `/newbot`，
想出一个名字和用户名 - BotFather 将发送一个类似的字符串。
安装人员将立即通过 Telegram 进行检查。
2. **谁控制。** 打开您的机器人并发送 `/start` -
安装人员会亲自看到您的 ID。如果不起作用，ID 会告诉您 `@userinfobot`。

### 他能做什么

|部分|在两种模式下 |
|---|---|
|代理|启动、停止、重新启动、状态 |
|状态 |端口、域、正常运行时间、连接、唯一地址、流量 |
|数据中心| `/dc`：RTT、每个 DC 的作者和报道、缩减通知 |
|用户 |添加、删除、启用、禁用、重命名 |
|限制 |连接数、地址、流量配额、有效期 |
|友情链接 |用户选择，可点击 `tg://` 链接和二维码 |
|交通 |表：每个用户的数量、连接数和唯一地址
|可用性 |裁决、通过探测、检查、期间、阈值、配额进行分析 |

如果无法直接访问主机的 Telegram 服务器，则可以为机器人提供本地
SOCKS5 - 机器人菜单中的“Proxy for Telegram”项目，其页面上的卡片
面板或 `mtproxyl tgbot set proxy socks5://127.0.0.1:1080`（`off` - 背面
直接地）。您自行启动代理：MTProxyL 不会安装它，也不监视它。
该方案仅接受`socks5://`；对于她来说，它被放置在机器人的 venv 中
`aiohttp-socks`，它与机器人代码更新一起到达。

在管理员模式下，添加**备份**：收集存档并将其发送到聊天室，
根据计划自动备份（默认 05:30，文件聊天 - 可选）。

所有命令都列在`/help`中，主菜单是`/menu`。

聊天中的菜单**相同且始终位于底部**：下一个屏幕被相同的消息占据，
当需要移动菜单时，旧菜单将被删除，新菜单将出现在
最后一条消息。还可以链接二维码和可访问性检查结果
菜单屏幕。该机器人会从信件中删除命令和问题答案，因此
历史上唯一留下的就是人们寻找它的目的：通知
观察者和备份文件。用户、流量和探测列表
示于表中。

### 通知

当**状态发生变化**时，它们就会出现，而不是每次检查时都会出现：“代理在撒谎”一次
五分钟后，一个小时后他们就会停止阅读。

- 来自俄罗斯的可用性低于阈值 - 以及何时返回；
- Telegram 数据中心的覆盖范围降至阈值以下 - 以及何时恢复；
- 代理停止响应 - 当它启动时；
- 用户配额已满或已过期限；
- 自动备份的结果（管理器模式）。

数据中心的阈值对于机器人、面板和菜单来说是通用的 - 它存在于设置中
MTProxyL（`DC_THRESHOLD`，默认 80%）。三个地方的变化：点
**Telegram 机器人→通知**中的“数据中心覆盖阈值”，在卡片中
仪表板上的数据中心和 `mtproxyl dc threshold` 命令。零（又名
`off`) 完全关闭警告：表格和数字保留，但
机器人和面板都不会告诉您有关回撤的信息。

发送内容和检查频率 - 在机器人菜单 (`/settings`) 和菜单中
MTProxyL：**电报机器人 → 通知和计时器**。

### 它是如何工作的

放置在`/opt/mtproxyl-tgbot`：venv中的python，服务`mtproxyl-tgbot`，
`config.json` 中的设置，权限为 600。您需要大约 300 MB 的磁盘空间和软件包
`python3-venv`、`curl`、`qrencode`；安装人员自行安装。唯一的一个
可选 - `qrencode`：没有它，链接将没有二维码，其他一切
作品。使用您自己的帐户进行操作
无需登录的 `mtproxyl-tgbot` 条目 - **不是来自 root**。转到 MTProxyL
根据 `/etc/sudoers.d/mtproxyl-tgbot` 中指定的子命令列表，通过 `sudo`：
允许的内容正是机器人实际调用的内容。

机器人仅响应管理员列出 ID 的用户；列表已读
在每条消息上，因此从菜单中添加的消息可以立即访问，而无需
重新启动服务。

机器人代码随脚本一起更新：`mtproxyl update` 下载它，
重写 sudo 权限和服务单元，然后重新启动它。

### 来自面板

一切都在 [web panel](#panel), **Telegram bot** 部分 - 在两个中
模式：服务状态和日志、通过表单安装（令牌和您的 Telegram ID）、
启动、停止、代码更新、通知和检查周期、自动备份、
管理员列表和删除。安装在后台进行，日志相同
与其他长时间操作相同的步骤：venv 和 aiogram 需要几分钟。

---

<a id="panel"></a>

## 网页面板 MTProxyL-Panel

MTProxyL 可以执行的所有操作的可选 Web 界面：用户、流量、
模式切换、Selfmask、限制器、Zapret2、封锁国家、路线和
备份。该界面为俄语，安装在一个二进制文件中。

每个用户都可以看到累计流量和连接IP的历史记录 -
在两种模式下。如果您安装 GeoIP 数据库（**附加组件** 部分中的按钮），
国家、城市和提供商将显示在地址旁边。

**来自俄罗斯的可访问性**部分显示了检查所看到的内容
[“Additions”](#availability)：俄罗斯探测器是否到达代理以及哪些探测器到达代理
我们并没有完全做到这一点。

该面板不会取代 MTProxyL，但可以在其之上运行 - CLI 和菜单仍然存在
主要控制方法。

### 安装

放置在代理发起之后**：面板需要一个正常工作的引擎
具有可用的 API。

```bash
mtproxyl panel install
```

或者通过菜单：**附加组件 → MTProxyL-Panel 网页面板**。

单独地，不使用 MTProxyL：

```bash
curl -fsSL https://raw.githubusercontent.com/Liafanx/MTProxyL/main/mtproxyl-panel/install.sh -o install-panel.sh
sh install-panel.sh install
```

安装程序询问端口（默认8080），安装后面板
可在 `https://<服务器地址>:8080` 访问。

安装程序单独询问将套接字绑定到哪里：到所有接口或
仅在 `127.0.0.1` 上。在第二种情况下，无法从外部访问面板 - 端口不可用
它完全服从，没有什么可以暴力破解的，但是他们通过 ssh 隧道访问它：

```bash
ssh -L 8080:127.0.0.1:8080 <用户名>@<服务器地址>
# 在浏览器中打开 http://127.0.0.1:8080
```

此模式下的加密不可配置：浏览器的通道由 ssh 本身加密，并且
沿着环路，交通不会离开汽车。

> 该面板与 MTProxyL 分开发布 - 其版本标有 标签
> `mtproxyl-panel-vX.Y.Z`。虽然没有这样的释放，但面板可以直接组装
> 来自线程：`sh install-panel.sh install --from-source=dev`。如果你有 Docker
> 程序集在其中运行，并且不会将工具链留在服务器上；否则你将需要
> Go 1.25+ 和 Node.js 20+。 `mtproxyl panel install` 会自己建议这一点。

### 管理

```bash
mtproxyl 面板状态 # 状态
mtproxyl 面板重新启动 # 重新启动
mtproxyl panel disable #禁用而不删除
mtproxyl 面板启用 # 启用返回
mtproxyl panel uninstall #卸载（会询问是否保留配置和数据）
```

`disable` 停止服务并将其从自动启动中删除 - 之后
重启后面板不会升起。二进制、配置、密码和证书
保持原样，`enable` 返回所有内容原样。菜单上也有同样的内容：
**附加组件 → Web 面板**，“禁用（不删除）”项目。

单独地，没有 MTProxyL - 与安装相同的 `install.sh`：

```bash
curl -fsSL https://raw.githubusercontent.com/Liafanx/MTProxyL/main/mtproxyl-panel/install.sh | sudo sh -s -- uninstall
curl -fsSL https://raw.githubusercontent.com/Liafanx/MTProxyL/main/mtproxyl-panel/install.sh | sudo sh -s -- purge
```

这种形式需要管道中的 `-s --` - 没有 `-s` `sh` 将尝试
将 `uninstall`/`purge` 作为文件打开，而不是将它们作为参数传递给安装程序。
`uninstall` 保留配置和数据（登录名和密码哈希值 - 重复
安装将找到它们并跳过向导），`purge` 会删除所有内容，包括
系统用户。更多详细信息 - [mtproxyl-panel/README.md](mtproxyl-panel/README.md#removal-without-mtproxyl)。

### 权利

该面板在其自己的非特权用户下运行 `mtproxyl-panel`。
对于需要 root 的命令，安装程序会创建
`/etc/sudoers.d/mtproxyl-panel-mtproxyl` - 允许的**特定**列表
命令，而不是完全运行 `mtproxyl` 的权利。当您禁用集成或
当您删除面板时，该文件也会被删除。

该列表已命名，因此新版本中出现的命令将无法开始工作，
直到文件被覆盖。从 1.6.2 开始，这是由其自身完成的：更新其面板后的面板
同一个按钮调用 `mtproxyl panel grant`，然后 `mtproxyl update` 重新释放
CLI 更新后的列表。手动做同样的事情 - `mtproxyl panel grant`。

### 限制

- 无法从面板更新远程引擎：内置机制被设计
到 systemd 服务，在管理器模式下，引擎在 Docker 中运行。使用
  `mtproxyl engine`.
- 交互式向导 `selfmask setup` 仅保留在 CLI 中：从面板
参数单独指定并使用 `selfmask apply` 命令应用。
- 一名管理员，无角色和 2FA。
- 备份、路线、专家参数和超级专家仅在
管理器模式 - 在 Reanimator 中它们是隐藏的，因为它们需要配置的所有权。
- 检查服务器限制（censorcheck）尚未移至面板：它
从网络执行第三方脚本。该命令保留在 MTProxyL 菜单中。
- **Ubuntu 26+:** 如果安装在 `visudo: invalid sudoers file` / 上崩溃
`wildcards are not allowed in command arguments` - 系统切换到
sudo-rs，其 `visudo` 尚不支持 sudoers 参数中的 `*`。
`sudo update-alternatives --set sudo /usr/bin/sudo.ws` 返回
经典 sudo，之后安装将继续。

详细信息 - [mtproxyl-panel/README.md](mtproxyl-panel/README.md)。

---

<a id="ios-fixes"></a>

## 过时的 iOS 修复

> 通过菜单 `[7] NFT → [12] 过时设置` 可用。
> 使用 **Zapret2 修复** 或 **Smart By-MEKO** 时，不需要这些修复。

### 选项 1 - TCP 保活

通过 `sysctl` 加快对死套接字的检测。

### 选项 2 - MSS + 重定向

iOS 的单独端口，MSS=92。仅适用于经典模式。

### By-MEKO系统的优化

TCP 保持活动 45 秒、BBR、扩展队列。菜单：`[7] → [11]`。

---

<a id="expert-details"></a>

## 专家模式 - 更多细节

通过带有验证的目录管理**任何** telemt `config.toml` 参数。

优先级：`config.toml → tunings.conf → expert.conf`

支持的部分：`general`、`general.modes`、`general.links`、`general.telemetry`、`network`、`server`、`server.listeners`、`server.conntrack_control`、`server.api`、`timeouts`、`censorship`、 `censorship.tls_fetch`、`access`、`logging`、`web`、`web.limits`、`web.timeouts`、`web.debug`

WEB 部分被完全覆盖：`[web]` 中有 3 个键，`[web.limits]` 中有 46 个键，`[web.limits]` 中有 21 个键
`[web.timeouts]` 和 `[web.debug]` 中的 9。 `[web] enabled` 和 `carrier` 不包括在这里 -
它们归 `mtproxyl web` 所有。整个表`[web.limits]`仅适用
重新启动引擎，目录会通过热重载标记发出警告。

**目录外的参数。** Telemt 有表部分，其键已预先确定
不要列出它们 - 它们是由用户自己设置的。目录无法描述此类对
也许这就是为什么他们有 `--raw` 的原因：

```bash
mtproxyl expert set --raw <section> <key> <value>
```

该值未被检查 - 您对此负责，MTProxyL 检查
只有登记表。其他一切都如常进行：这对夫妇住在
`expert.conf`，在 `expert list` 中可见，通过“专家清除 <section>”删除
`关键字`。不能在 TOML 中裸写的键（例如，用点），
写在引号中 - 否则 TOML 会将其读取为嵌套的路径
表，而不是作为键。

### 超级专家模式

极端形式：您自己管理引擎配置； MTProxyL 不会生成它。

它可以在主菜单（“超级专家模式”）中或通过命令 `mtproxyl superexpert on` 激活。
第一次打开时，`/opt/mtproxyl/superexpert.toml` 被创建为当前工作的副本
config - 然后手动编辑该文件。在每次代理启动之前，它都会被复制到位
`config.toml`，因此通过正常重新启动即可应用更改。

启用该模式后，管理器不会向配置添加任何内容：“管理机密”，
“设置”、“专家模式”、`tune set` 和 `expert set` 被阻止 - 用户
端口、域和其他所有内容都在您的文件中设置。主机设置（NFT、Zapret2、
自我掩码、地理封锁、备份）照常工作，端口来自您的配置
在 MTProxyL 设置中选取，以便规则和链接保留在所需端口上。

当您关闭文件时，它会被保存：下次打开它时，将使用相同的文件。文件
最终进行备份和迁移。模式开启时主菜单中显示
“超级专家模式已启用。”

---

<a id="architecture"></a>

## 模块化架构

```
/opt/mtproxyl/
├── mtproxyl.sh # 主脚本 + CLI 调度程序
├── lib/
│ ├── color.sh # UI：颜色、符号
│ ├── utils.sh # 实用程序、验证、CLI 处理程序
│ ├── settings.sh # 设置
│ ├── detector.sh # Reanimator：检测别人的telemt + 点调优
│ ├── Secrets.sh # 用户秘密
│ ├── config.sh # 生成config.toml
│   ├── docker.sh                # Docker
│ ├── binengine.sh # 二进制引擎：systemd下的MTProxyL-Telemt
│ ├── engine.sh # Telemt 版本
│ ├── Traffic.sh # 指标、流量、IP用户历史记录
│ ├── geoblock.sh # 地理封锁
│ ├── geoip.sh # GeoIP数据库：国家、城市、提供商
│   ├── upstream.sh              # Upstream
│ ├── warp.sh # 通过 WARP 路由到 Telegram (warpscout)
│ ├── backup.sh # 备份
│ ├── nft.sh # NFT 限制器 + Zapret2 修复 + iOS 修复
│ ├── selfmask.sh # Selfmask (PQ nginx + LE / 自签名证书)
│ ├── web.sh # WEB 代理：监听器、虚拟主机、nginx、链接
│ ├── panel.sh # 安装和管理网页面板
│ ├── Expert_catalog.sh # Telemt参数目录
│ ├── Expert_mode.sh # 专家模式
│ ├── settings_cli.sh # 面板设置的机器输出
│ ├── tui_main.sh # 主菜单
│ ├── tui_proxy.sh # 子菜单：代理
│ ├── tui_secrets.sh # 子菜单：秘密
│ ├── tui_links.sh # 子菜单：链接
│ ├── tui_settings.sh # 子菜单：设置
│ ├── tui_security.sh # 子菜单：安全
│ ├── tui_traffic.sh # 子菜单：交通
│ ├── tui_engine.sh # 子菜单：引擎
│ ├── tui_backup.sh # 子菜单：更新和备份
│ ├── tui_expert.sh # 子菜单：专家模式
│ ├── tui_nft.sh # 子菜单：NFT + Zapret2
│ ├── tui_selfmask.sh # 子菜单：selfmask
│ ├── tui_web.sh # 子菜单：WEB代理
│ ├── tui_addons.sh # 子菜单：附加组件
│ ├── tui_warp.sh # 子菜单：通过 WARP 发送电报
│ ├── tui_detect.sh # 子菜单：目标/模式（Reanimator）
│ └── install.sh # 安装程序+卸载程序
├── engine/ # 二进制引擎：mtproxyl-telemt 和 .prev
├── mtproxy/config.toml # Telemt 配置（二进制文件有 telemt.toml）
├── settings.conf # MTProxyL 设置
├── Secrets.conf # 秘密
├── expert.conf                  # Expert override
├──tunings.conf # 快速调优
├── nft-rules.conf # NFT 设置（包括 Zapret2）
└── backups/
```

Web 面板是此目录中 `mtproxyl-panel/` 目录中的一个单独组件。
存储库：Go + React，编译成具有内置前端的一个二进制文件，
由您的安装程序安装。 MTProxyL 调用其安装程序并显示
状态，但不重复安装逻辑。

---

<a id="requirements"></a>

## 要求

|要求|详情 |
|-----------|--------|
| **操作系统** | Ubuntu 20.04+、Debian 11+、CentOS、RHEL、Fedora、Rocky、AlmaLinux、Alpine |
| **码头工人** |自动安装。不需要且未安装二进制引擎（`--engine binary`）|
| **系统** |二进制引擎强制：它运行 `mtproxyl-telemt` 服务 |
| **nftables** |自动安装 |
| **卷曲** |如果缺少则自动安装 |
| **自我面具** |仅限 Debian/Ubuntu。仅 Let's Encrypt 需要 A 记录域；自签名 - 不需要 |
| **内存** |至少 256 MB |
| **访问** |根 |
| **Bash** | 4.2+ |

---

<a id="uninstall"></a>

## 删除

```bash
mtproxyl uninstall
```

卸载时建议保密并删除selfmask/PQ nginx。
Docker、Let's Encrypt 和 Zapret2 证书 NFT 表会自动清除。

---

<a id="thanks"></a>

## 致谢

- **[MTPROTO-FIX-By-MEKO](https://github.com/Mekotofeuka/MTPR-FIX-By-MEKO)** - NFT智能模式的思想、TCP指纹、sysctl优化
- **[telemt_panel](https://github.com/amirotin/telemt_panel)** — 网页面板的基础
MTProxyL 面板。内核从那里获取：授权、二进制更新、
通过 WebSocket、GeoIP 搜索和 TOML 编辑器传输日志。一切
涉及 MTProxyL 本身 - 模式、Selfmask、限制器、备份、用户 -
建在上面

---

<a id="donate"></a>

## 支持作者

- [Cloudtips](https://pay.cloudtips.ru/p/ad2f7e4d)
- GRAM (TON) ```UQD1ExjBKk9o1w0IoZtTW6435Nn7XKSqKEz0PFR8jJ-Obv2k```
- USDT (TRC20) ```TV4dKp3wDd4CiiZ6xd16oGyTaHvBSaZo5j```
- USDT (BER20) ```0x72409601122fa16C37Bac0d7d712afE60907C41D```

---

## 执照

MIT

---

MTProxyL by LiafanX · [GitHub](https://github.com/Liafanx/MTProxyL)
