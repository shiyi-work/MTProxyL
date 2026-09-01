# MTProxyL

MTProxyL 是基于 [Telemt](https://github.com/telemt/telemt) 的 Telegram MTProto 代理管理器，支持 Docker 或独立二进制引擎，并提供可选的 MTProxyL-Panel Web 管理面板。

## 快速安装

```bash
wget -qO /tmp/mtproxyl-install.sh https://raw.githubusercontent.com/Liafanx/MTProxyL/main/install.sh
sudo bash /tmp/mtproxyl-install.sh
```

安装完成后运行 `mtproxyl` 打开交互式管理菜单。常用命令：

```bash
mtproxyl secret link       # 输出 Telegram 代理链接
mtproxyl status             # 查看服务状态
mtproxyl panel install      # 安装 Web 面板
mtproxyl backup create      # 创建配置备份
```

## Web 面板

面板源码位于 `mtproxyl-panel/frontend`，构建产物会嵌入 Go 服务的单个二进制文件中。当前公开分支默认使用简体中文界面，协议字段、API 返回值和用户输入会保留原文，避免误解运维数据。

```bash
cd mtproxyl-panel/frontend
npm ci
npm run build
```

面板安装器会自动检测 Telemt API、监听地址和 TLS 配置。生产环境请使用 HTTPS、强密码，并将 API 端口限制在可信网络内。

## 运行模式

- **Manager**：MTProxyL 管理自己的 Telemt 引擎、配置、用户和升级。
- **Reanimator**：接管已有 Telemt 安装，只应用主机侧修复，不覆盖第三方配置。

两种模式共享代理链接、备份、网络诊断和面板能力。涉及真实服务器、支付、密钥或生产发布的操作，请先完成人工授权和变更审核。

## 说明

完整功能说明和历史变更仍保留在 [README.md](README.md)。中文文档会随公开分支逐步补齐；代码中的协议名称、路径、服务名和 API 字段保持兼容，不做翻译。
