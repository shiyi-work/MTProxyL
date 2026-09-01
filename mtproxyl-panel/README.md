# MTProxyL-Panel 中文说明

MTProxyL-Panel 是 Telemt 的 Web 管理面板。它通过 REST API/WebSocket 读取引擎数据，并在启用 MTProxyL 集成时调用受限的 MTProxyL CLI，提供代理运行、用户、网络防护、证书和运维管理。中文界面不会改写协议字段、API 值、错误详情或用户输入。

## 页面与功能

| 页面 | 功能 |
| --- | --- |
| 仪表盘 | 健康、运行时间、连接数、错误、用户数、活跃 IP、流量、Telegram DC 覆盖率；启动/重启/停止代理 |
| 俄罗斯可用性 | Globalping 外部探针、手动/定时检查、地址/端口/SNI、配额和历史结果 |
| 用户 | 创建、编辑、删除、启停、旋转密钥、TCP/IP 限制、流量配额、到期时间、代理链接、IP 历史和 GeoIP |
| 遥测 | 连接、ME 池、NAT/STUN、网络路径、事件、零值统计和上游质量等分区 |
| 安全 | API 只读、白名单、鉴权头、PROXY protocol、日志级别和生效状态 |
| 上游与 DC | 上游质量、数据中心、连接延迟、失败率和路由覆盖 |
| 配置 | 快速设置或 TOML 编辑器；Manager 模式按权限显示只读/可写区域 |
| 更新 | 检查面板和 Telemt 发布版本、校验、安装、回滚和操作日志 |
| 日志 | 实时日志流、过滤、复制和下载 |
| 工作模式 | Manager/Reanimator 切换，目标检测、引擎载体和传输模式 |
| 代理设置 | 端口、域名、FakeTLS、掩码、服务端口、并发和历史策略 |
| Selfmask | 域名、证书、网站模板、nginx 配置、验证、应用和停用 |
| WEB Proxy | WEB-only/combined、carrier、端口布局、域名、网站模板、链接和 nginx 配置 |
| 流量 | 按用户查看下载、上传、总量、连接和唯一 IP，支持排序 |
| 限流与防护 | Zapret2、Smart/Classic SYN limiter、iOS Fix、By-MEKO 参数和规则应用 |
| 国家/IP 封锁 | 国家黑白名单、IP/CIDR 列表、drop/reject 动作和规则状态 |
| WARP | socks、WireGuard interface、引擎 upstream 三种出口，扫描 endpoint 和位置 |
| 备份 | 创建、下载、恢复和保留策略 |
| 路由 | direct、SOCKS4/5、Shadowsocks、权重、scope、启停和测试 |
| 专家参数 | Telemt 参数目录、搜索、校验、保存和恢复生成值 |
| 超级专家 | 完整 `config.toml` 编辑、启用/停用和冲突提示 |
| 维护 | IP 历史深度/采样间隔、备份保留、组件状态 |
| Telegram 机器人 | token、管理员、通知、检查周期、自动备份、日志和服务控制 |
| 扩展 | PQ 域名检查、PQ OpenSSL 和 GeoIP 数据库安装 |

## 安装

通过 MTProxyL 安装：

```bash
mtproxyl panel install
```

也可以单独安装：

```bash
curl -fsSL https://raw.githubusercontent.com/shiyi-log/MTProxyL/main/mtproxyl-panel/install.sh -o install-panel.sh
sudo sh install-panel.sh install
```

安装器会检测活动模式的 Telemt API、配置文件、监听端口和证书。面板以低权限用户 `mtproxyl-panel` 运行，只有 sudoers 白名单中的具体命令才能执行 root 操作。

监听地址可设为 `127.0.0.1`，再通过 SSH 隧道访问：

```bash
ssh -L 8080:127.0.0.1:8080 user@server
```

## 构建和开发

```bash
cd mtproxyl-panel
make
make release
cd frontend && npm ci && npm run build
```

需要 Go 1.25+、Node.js 20+。开发命令：`make dev-frontend`、`make dev-backend`、`make hash-password`。翻译映射位于 `frontend/src/lib/i18n.ts`，动态页面由轻量观察器补齐。

## 配置

默认文件为 `/etc/mtproxyl-panel/config.toml`：

```toml
[server]
listen = "0.0.0.0:8080"
tls = true

[mtproxyl]
enabled = true
script_path = "/opt/mtproxyl/mtproxyl.sh"
install_dir = "/opt/mtproxyl"
use_sudo = true
```

关闭 `mtproxyl.enabled` 后，面板仍可作为普通 Telemt 面板使用，但 MTProxyL 专属页面会隐藏。Globalping token、检查目标、周期和探针数量由 MTProxyL 的 `availability` 命令或对应页面管理。

## 数据来源与应用方式

- Telemt API 提供用户、连接、流量、配置和遥测。
- MTProxyL CLI 提供模式切换、Selfmask、WEB、限流、Geo/IP 封锁、WARP、备份和路由。
- 累积流量与 IP 历史由 MTProxyL 持久化，和引擎当前会话数据分开显示。
- “保存”只写入参数；“保存并应用”还会执行规则、证书或网站部署。需要重启的设置会明确提示。
- 同一时间只允许一个跨文件操作，避免备份、切换模式和配置重建互相覆盖。

## 权限、安全与限制

面板不会以 root 运行。安装器生成精确到命令和参数的 sudoers 白名单，不授予任意 root shell。MTProxyL 增加新命令后，需要重新运行 `mtproxyl panel install` 刷新白名单。

- Manager 的 Docker 配置可能是只读挂载，普通配置页可能只读，应使用代理设置/专家参数。
- Reanimator 不拥有第三方配置，不显示完整备份、路由、专家和超级专家页面。
- Selfmask 交互式向导只在 CLI 中运行，面板使用非交互式 `set` + `apply`。
- 面板没有多角色和二次认证；管理员会话可执行当前模式允许的 root 操作。
- 本机健康或端口可达不代表 Telegram 客户端协议登录成功，也不代表外部探针或生产环境结果。

生产环境建议使用 HTTPS、强密码，并将 API、指标和面板监听限制在 localhost/可信网段；不要公开 token、私钥、session、完整链接或加密备份口令。

## 验证

```bash
gofmt -l .
go vet ./...
go test ./...
cd frontend && npx tsc --noEmit && npm run build
```

原始俄文说明见 [README.ru.md](README.ru.md)。

## 原作者与致谢

MTProxyL 及 MTProxyL-Panel 由 **LiafanX** 创建和维护。本中文发行仓库位于 [github.com/shiyi-log/MTProxyL](https://github.com/shiyi-log/MTProxyL)，原项目地址：[github.com/Liafanx/MTProxyL](https://github.com/Liafanx/MTProxyL)。

面板基于 [amirotin/telemt_panel](https://github.com/amirotin/telemt_panel)，沿用了认证、二进制更新、WebSocket 日志、GeoIP 查询和 TOML 编辑器，并在其上增加 MTProxyL 的模式、Selfmask、WEB、限流、路由、备份和机器人集成。

特别感谢：

- [telemt/telemt](https://github.com/telemt/telemt)：Rust Telemt 引擎和 API。
- [Mekotofeuka/MTPR-FIX-By-MEKO](https://github.com/Mekotofeuka/MTPR-FIX-By-MEKO)：Smart NFT 限流与系统优化思路。
- 所有提交问题、修复、测试和部署反馈的社区贡献者。

版权归属、许可证和上游项目许可证保持不变；中文化不会替代或删除原作者及上游项目的署名。
