# MTProxyL-Panel 中文版

MTProxyL-Panel 是 Telemt 的 Web 管理面板，额外提供 MTProxyL 的模式切换、Selfmask、限流、Zapret2、国家/IP 封锁、路由、备份和 Telegram 机器人管理。

## 构建

```bash
cd frontend
npm ci
npm run build
```

构建后的前端由 Go 服务嵌入并提供，无需单独部署 Nginx。中文翻译位于 `frontend/src/lib/i18n.ts`：通用文案通过集中映射处理，动态渲染的页面元素由轻量 DOM 观察器补齐。API 字段、协议值、错误详情和用户输入不会被擅自改写。

## 安全建议

- 首次安装后立即修改管理员密码。
- 面板优先使用 HTTPS，或仅监听 `127.0.0.1` 并通过 SSH 隧道访问。
- 不要把 Telemt API 端口直接暴露到公网。
- 备份、升级、重启和删除操作会影响现网服务，执行前请确认目标实例和维护窗口。
