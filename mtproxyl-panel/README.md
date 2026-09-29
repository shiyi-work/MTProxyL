# MTProxyL-Panel

> 中文说明：[README.md](README.md)。

**telemt** 引擎上基于 Web 的代理控制面板，具有主机支持
**MTProxyL** 功能：模式切换、Selfmask、限制器、Zapret2、
封锁国家、路线和备份。

一个静态二进制文件：前端内置于其中，没有单独的 Web 服务器
需要。界面已汉化为中文。

---

## 快速安装

该面板是在代理启动后**安装的 - 它需要一个有效的远程终端
具有可用的 API。

### 来自 MTProxyL（推荐）

```bash
mtproxyl panel install
```

或者通过菜单：`mtproxyl` → **附加组件** → **Web 面板 MTProxyL-Panel**。

与 MTProxyL 的集成将自动启用，仅授予 sudo 权限
到所需的命令。

### 分别地

```bash
curl -fsSL https://raw.githubusercontent.com/Liafanx/MTProxyL/main/mtproxyl-panel/install.sh -o install-panel.sh
sh install-panel.sh install
```

安装程序将要求输入管理员登录名和密码（密码两次），并且
其余的将由他自己确定并显示以供确认。

如果安装了 MTProxyL，则 API 地址取自该模式的引擎配置**，
当前处于活动状态**：对于经理来说，这是他自己的配置，对于
resuscitator - 别人目标的配置，以及它自己的端口。授权标头，
如果在引擎配置中指定了它，它也会被替换。在编写配置之前
安装程序验证 API 是否实际响应。

在 Manager 模式下，引擎在 Docker 中运行，因此二进制文件的路径和
安装程序不会要求 systemd 服务 - 它们不在那里；相反，他
配置从容器读取日志。

该面板与 MTProxyL 分开发布，其版本标有标签
`mtproxyl-panel-vX.Y.Z`。具体版本可以明确指定：

```bash
sh install-panel.sh install mtproxyl-panel-v1.0.3
```

### 从分支构建，无需发布

直到版本发布（或检查新分支），面板才会被收集
直接从源头：

```bash
sh install-panel.sh install --from-source=dev
```

如果服务器有Docker，构建就会进入其中，而服务器上的工具链不会
将保留。 MTProxyL 本身还组装了远程通信引擎。如果没有 Docker，你将需要
Go 1.25+ 和 Node.js 20+。在这两种情况下，您都需要 `git`。

### 使用 GitHub Container Registry 镜像

面板镜像由 GitHub Actions 自动构建并发布到 GHCR：

```text
ghcr.io/shiyi-log/mtproxyl-panel
```

Pull Request 只验证多架构构建，不会发布镜像；`main` 分支和版本标签会
发布 `linux/amd64`、`linux/arm64` 镜像，并生成提交 SHA 标签。公开镜像无需
登录即可拉取：

```bash
docker pull ghcr.io/shiyi-log/mtproxyl-panel:latest
```

使用宿主机网络和只读配置启动面板（证书、缓存等数据保存在宿主机）：

```bash
docker run -d \
  --name mtproxyl-panel \
  --network host \
  --restart unless-stopped \
  -v /etc/mtproxyl-panel/config.toml:/etc/mtproxyl-panel/config.toml:ro \
  -v /var/lib/mtproxyl-panel:/var/lib/mtproxyl-panel \
  ghcr.io/shiyi-log/mtproxyl-panel:latest
```

配置中的 `telemt.url` 必须指向容器可访问的引擎 API。使用
`network_mode: host` 时可以直接使用宿主机地址；如果使用自定义网络，
请改为对应的服务名和端口。镜像的发布不包含任何服务器配置、密码或密钥。

当 CLI 未提供时，`mtproxyl panel install` 自行选择此路径
`main`：面板版本是从 `main` 编译的，不包含来自您分支的编辑，因此
安装它会被认为是错误代码的“成功”安装。关于 `main`
安装了一个版本，并且仅当没有版本时才提供源构建。

安装面板后，安装程序询问默认端口是否为 8080
可在 `https://<服务器地址>:8080` 访问。

### 仅限本地机器

安装程序单独询问在哪里绑定套接字：

- **从所有界面**（默认）- 从 Internet 打开面板；
- **仅来自本机** - `listen = "127.0.0.1:<端口>"`，端口不会对外监听
根本不听。

第二个选项关闭整个面板与互联网的连接：从外部看不到任何东西。
端口，没有登录表单，也就是没有什么可以暴力破解的。他们通过这样的面板
ssh隧道：

```bash
ssh -L 8080:127.0.0.1:8080 <用户名>@<服务器地址>
```

并在浏览器中打开 `http://127.0.0.1:8080`。

安装程序不会询问此模式下的加密，并将 HTTP: 保留为
浏览器中，连接是在 ssh 内部建立的，但流量不会通过循环离开机器 -
自签名证书只会在每个证书上添加浏览器警告
入口。为这样的面板发布 Let's Encrypt 也是没有意义的，而且 `mtproxy
panel cert` 将对此发出警告：无法通过域访问它。如果面板晚了
您将在外部需要它 - 更改配置中的 `listen` 并重新启动它。

### 加密

面板接受管理员密码并发出会话令牌，因此
安装程序询问 TLS 并提供默认启用它：

|选项 |何时合适|
|---|---|
|自签名证书 |默认：立即生效，浏览器会警告一次 |
|让我们加密 |此服务器上有一个带有 A 记录的域 |
|您的证书|已经有 .crt 和 .key 文件 |
|没有加密 |仅适用于通过本地主机或隧道访问 |

该面板会在首次启动时自行创建自签名证书等
不碰：重新启动它不会改变它，所以浏览器警告
会出现一次。如果没有 TLS，会话 cookie 不会收到 `Secure` 标志 - 关于此
面板在启动时写入日志。

让我们对已颁发证书的域进行加密 - 通常是这样
同一服务器上的 Selfmask - 面板不会释放第二个，而是获取准备好的一个：
然后它不需要自己的 ACME，端口 80 保留用于 nginx 存根、扩展
是 certbot 吗？相同的交换在相反的方向上工作：Selfmask，
面板配置后，将其证书传输给它本身。

如果没有现成的证书且 80 端口繁忙，则 MTProxyL 接管该问题：
面板自己的 ACME 在启动和每次更新时都需要一个端口，并且它
可以为 Selfmask 存根提供域验证，或者释放端口
几秒钟。安装程序会警告您并立即提供版本
安装后；您可以使用命令 `mtproxyl panel cert <域名>` 重复它或
通过选择 MTProxyL 面板菜单中的“颁发证书”项。

### 管理

通过 MTProxyL：

```bash
mtproxyl panel status # 状态
mtproxyl panel restart # 重启
mtproxyl panel uninstall #卸载（会询问是否保留配置和数据）
```

直接-面板安装时没有MTProxyL，所以通常的操作用它
不必通过其 CLI：

```bash
sudo systemctl status mtproxyl-panel
sudo systemctl restart mtproxyl-panel
journalctl -u mtproxyl-panel -f
```

删除 MTProxyL 本身 (`mtproxyl uninstall`) 时，面板不会被删除
默默地 - 安装程序将单独询问。如果离开，整合
禁用：删除对消失的 MTProxyL 脚本的 sudo 权限，并且
设置`enabled = false`，之后面板正常工作
远程通讯面板

### 不使用 MTProxyL 进行删除

与安装相同的 `install.sh` - 采用两种等效方式：

```bash
# 已下载为 install-panel.sh（请参阅上面的“单独”）：
sudo sh install-panel.sh uninstall
sudo sh install-panel.sh purge

# 不保存到磁盘 - 直接从管道：
curl -fsSL https://raw.githubusercontent.com/Liafanx/MTProxyL/main/mtproxyl-panel/install.sh | sudo sh -s -- uninstall
curl -fsSL https://raw.githubusercontent.com/Liafanx/MTProxyL/main/mtproxyl-panel/install.sh | sudo sh -s -- purge
```

管道中的 `-s --` 需要采用这种形式：没有 `-s` sh 将尝试
打开 `uninstall`/`purge` 作为脚本文件的路径而不是传递它们
给安装程序的参数。

| | `uninstall` | `purge` |
|---|---|---|
|服务和二进制 |被删除 |被删除 |
| sudo 权限 (`/etc/sudoers.d/mtproxyl-panel*`) |被删除 |被删除 |
|配置（`/etc/mtproxyl-panel`）|仍然 |已删除 |
|数据（`/var/lib/mtproxyl-panel`）|留下 |被删除 |
|系统用户`mtproxyl-panel` |仍然 |已删除 |

该配置存储管理员的登录名和密码哈希值 - 在 `uninstall` 之后
重新安装找到它并跳过设置向导、密码
保持不变。 `purge`什么也没留下。

### 已知问题

**Ubuntu 26+：安装在 `visudo: invalid sudoers file` 上崩溃。**

```
sudoers:15:37: syntax error: wildcards are not allowed in command arguments
mtproxyl-panel ALL=(root) NOPASSWD: /usr/bin/journalctl -u telemt -n * --no-pager -o short-iso
```

默认情况下，`sudo` 是 sudo-rs （用 Rust 重写的实现），它的
`visudo` 尚不知道命令参数中的符号 `*` - 以及部分规则
sudoers 面板依赖于它（例如，读取一系列日志行）。
安装程序将在出现错误时显示相同的提示。治疗中
切换到经典 sudo：

```bash
sudo update-alternatives --set sudo /usr/bin/sudo.ws
```

此后，可以重复安装。

---

## 他能做什么

### 来自远程通讯

|部分|机会 |
|---|---|
|仪表板 |来自俄罗斯联邦的运行状况、正常运行时间、连接、流量、按类别分类的错误、可用性摘要；在桥打开时启动、重新启动和停止发动机 |
|俄罗斯供货情况 |使用 Globalping 探针进行外部代理检查、计划自动检查、您自己的检查地址 |
|电报机器人 |机器人的安装和配置：服务、通知、检查周期、自动备份、管理员、日志 |
|用户 |使用 GeoIP 创建、编辑、删除、配额、`tg://` 链接、累计流量、IP 历史记录 |

> **在管理器模式下，用户由 MTProxyL 管理，而不是引擎。** 它的配置
> 安装在只读容器中，因此 telemt 无法
> 记录用户并响应“设备或资源忙”。面板创建
> 通过 `mtproxyl secret` 编辑和删除它们，但仍然进行统计
> 来自引擎 API。秘密只能在编辑-设置时重新发布
> 任意 MTProxyL 都不能。
>

> 出于同样的原因，您无法从面板保存引擎配置：页面
> 该模式下的“配置”仅可查看。端口、域和
> 屏蔽在“代理设置”中更改，其余在“专家”中
> 参数”或“超级专家”。
|遥测| 11个部分：门、ME池、上游质量、NAT/STUN、自检等|
|安全|只读模式、白名单、授权标头、有效限制 |
|配置|快速设置表单和完整的 TOML 编辑器 |
|日志 |带过滤器和下载的流媒体|
|更新 |带有校验和验证和回滚的面板更新；启用桥接 - 并更新 MTProxyL 本身 |

> **累积流量和 IP 历史记录并非来自引擎。** 它的列表
> “活动”/“最近”仅适用于当前会话，重新启动后为空
> 目标或用户停机时间。 MTProxyL 将两者保存在磁盘上并将其返回
> 使用相同的用户名，因此会话卡也可见
> 状态，并在整个时间内累积 - 在两种模式下。
>

> Systemd 定时器 MTProxyL 补充历史记录，未打开面板：之前
> 仅在请求用户列表时记录地址，即
> 当浏览器打开时。快照频率-“维护”→IP历史间隔。
>

> 仅当安装了 GeoIP 数据库时才会显示国家、城市和提供商：
> “附加组件”部分或 `mtproxyl geoip install`。面板也将拾起
> 基本由系统包安装，无需重新启动即可注意到。

> **“来自俄罗斯的可用性”回答了服务器询问其自身的问题
> 不能。** 代理可以在服务器上完全健康，但仍然死机
> 对于用户：该地址被国家过滤器关闭，端口为所有人提供
> 其余部分开放。 Globalping 探针的公共网络执行
> 使用代理端口进行 HTTPS 握手 - 特别是来自俄罗斯居民
> （眼球）网络，因为过滤应用于订户流量，并且
> 数据中心内的探测器可以轻松查看无法从家里访问的服务器。
>

> 收到的 TLS 证书被视为成功：这与握手相同
> 由 Telegram 客户端完成，因此 - 与简单的 TCP 连接不同 -
> 还有一种值得注意的情况是，端口响应，但会话在握手时中断。
>

> 从面板 1.0.7 开始，检查由 MTProxyL 本身使用计时器执行
> `mtproxyl-availability.timer`：菜单和
> 电报机器人，并且当选项卡关闭时它不会消失。面板显示
> 测量并要求使用按钮再次检查。
>

> 计划扫描通过页面上的开关关闭 - 状态
> 在仪表板上可见。它花费了配额并转向代理，但并不是每个人都需要它；
> 不管怎样，“立即检查”按钮都有效。默认启用。
>

> 面板确定要检查的内容（Selfmask 存根的域，链接
> 地址，否则为外部IP；端口和假 SNI - 用于当前模式）。表格**“什么”
> 勾选“**允许您手动设置地址、端口和SNI：自动检测
> 盲目地只有运营商知道地址 - CDN 代理，第二个域
> 同一服务器，转发端口。空字段意味着“自己定义”
> 并且在提示中有些东西将被替换。

### 来自 MTProxyL

仅在启用集成时出现。

|部分|机会 |
|---|---|
|营业时间 |切换 Manager ⇄ Reanimator，选择容器的命运、检测到的目标的状态 |
|代理设置|端口、FakeTLS 域、屏蔽、服务端口 - 16 种 MTProxyL 设置 |
|网页代理|传输、域、布局、站点模板、链接和自定义 nginx.conf 编辑器 |
|自我面具|域名、证书、站点模板、应用程序、验证和相同的 nginx.conf 编辑器 |
|服务 | IP 历史记录深度及其快照频率（两种模式）、备份存储（仅限管理器）|
|交通 |用户双向累计流量，按任意列排序|
|限制器和保护| Zapret2 和 Smart (By-MEKO) 作为互斥的方法，经典和 iOS Fix v1/v2 - 过时，25 个带验证的参数 |
|封锁国家|正常和反向模式、规则状态以及重启后的恢复 |
|路线 |传出路由 MTProxyL：直接、SOCKS4/SOCKS5（例如 WARP）、Shadowsocks、权重和范围 |
|备份 |创建、恢复、下载|
|专家参数| 189个发动机参数按节、搜索、重置生成|
|超级专家 |编辑器中的整个引擎配置，打开和关闭模式 |
|附加组件 |检查后量子密钥交换的域，安装 GeoIP 数据库 |
| MTProxyL 更新 |仪表板上发布版本的通知，使用杂志一键安装 |

---

## 集成如何运作

telemt 引擎提供 REST API - 从那里用户、统计数据和
配置。但切换模式、Selfmask 和防火墙规则都处于同一级别
主机，API 不涵盖它们。对于他们，面板调用 MTProxyL CLI
(`internal/mtproxylctl`) 并解析其输出。

该面板在其非特权用户下运行
`mtproxyl-panel`。 MTProxyL 命令需要 root，因此安装程序会创建
`/etc/sudoers.d/mtproxyl-panel-mtproxyl` - **特定允许的列表
命令**，而不是完全运行 `mtproxyl` 的权利。该文件被删除时
禁用集成以及移除面板时。

名单反面：新版本引入的命令，sudo
在文件被重写之前不会让您通过，并使用自己的按钮更新面板
仅二进制更改。专家组直接回应这样的拒绝：“没有足够的权利
sudo，更新它们：`mtproxyl panel install`”。

来自浏览器的值会被检查两次：在调用之前由面板检查，
MTProxyL 本身根据其参数目录。

### 参数和应用 - 两个不同的步骤

MTProxyL 将保存参数和应用参数分开，面板重复此操作。
限制器和自我屏蔽页面都有两个按钮：**保存和应用**
同时执行这两个步骤，**“仅保存”** - 推迟申请。

面板不启动交互式向导 MTProxyL：绕过确认
他们会采用默认值并忽略在中选择的内容
界面。使用非交互式命令 - `nft set` +
`nft apply`, `selfmask set` + `selfmask apply`.

---

## 配置

完整示例（包含注释）位于
[`config.example.toml`](config.example.toml).

集成部分：

```toml
[mtproxyl]
enabled = true
script_path = "/opt/mtproxyl/mtproxyl.sh"
install_dir = "/opt/mtproxyl"
use_sudo = true
# command_timeout = "10m"
```

使用 `enabled = false`，MTProxyL 部分被隐藏，面板的工作方式如下
远程通讯的常规面板。

可用性检查是在MTProxyL中配置的，不是这里：

```bash
mtproxyl 设置 set AVAILABILITY_INTERVAL 15 # 周期，分钟
mtproxyl 设置 set AVAILABILITY_PROBES 20 # 要检查的探针，最多 50 个
mtproxyl settings set AVAILABILITY_THRESHOLD 50 # bot 中的通知阈值, %
mtproxyl 可用性代币 <token> # 配额 250 → 每小时 500 个积分
```

Globalping 每小时释放 250 个积分（带代币 500 个），1 个探针 - 1 个
信用;每 15 分钟 20 次探测 - 每小时 80 学分，其余的仍用于
手动检查。所花费的时间被视为滑动小时，并且条形图显示
余。验证目的、token、自动验证直接在页面设置
“来自俄罗斯的可用性” - 也可以从 MTProxyL 菜单中获得它们。

面板配置中的 `[globalping]` 部分不再使用。左至
读取旧配置：`api_token` 和 `override_host` MTProxyL 从中获取
自己第一次联系时，剩余的密钥可以删除。

---

## 限制

- **启用集成后，无法从面板进行远程更新。**
内置机制是为 telemt 作为 systemd 服务而设计的，并且在模式
Manager MTProxyL 在 Docker 中运行引擎。通过 `mtproxyl engine` 更新。
- **自我屏蔽向导不会从面板启动。** 面板设置参数
（域、证书类型、模板）并使用命令 `selfmask apply` 应用它们；
交互式向导 `selfmask setup` 仅保留在 CLI 中。
- **一次一个操作。** 模式切换、Selfmask 设置、
恢复备份和应用规则不会并行运行 -
他们写入相同的设置文件。
- **一名管理员。** 没有角色或双因素身份验证。记住
该切换模式是主机上的根操作，可供会话所有者使用。
- **仅在管理器模式**备份、路由、专家参数和
超级专家：他们都​​依赖于对引擎配置的掌握，这
没有复活者模式。它们隐藏在界面中。
- **censorcheck 尚未迁移。** 检查服务器限制由第三方运行
从网上下载的脚本；您不应该通过单击网络上的按钮来执行此操作 -
该命令保留在 MTProxyL 菜单中。

---

## 从源代码构建

```bash
cd mtproxyl-panel
make # 前端 + 二进制
make release # 为 x86_64 和 aarch64 构建带校验和的版本
```

需要 Go 1.25+ 和 Node.js 20+。

发展：

```bash
make dev-frontend # Vite 热启动
make dev-backend # 使用本地 config.toml 运行
make hash-password # config.toml 的密码哈希
```

检查 CI 是否运行：

```bash
gofmt -l . && go vet ./... && go test ./...
cd frontend && npx tsc --noEmit
```

---

## 起源

该面板基于[telemt-panel](https://github.com/amirotin/telemt_panel)。
核心（授权、二进制更新、WebSocket 日志、GeoIP、TOML 编辑器）
从那里开始，在顶部添加了与 MTProxyL 的集成和俄语界面。
