# MTProxyL 最新同步、中文化与 Docker CI 设计

## 目标

在当前 `main` 工作区基础上同步 `origin/main` 的最新内容，继续完善默认用户路径的简体中文界面和运维文案，并增加可审计的多架构 Docker 镜像 CI。所有变更只在本地工作区完成，不自动推送到远端。

## 当前基线

- 远端：`https://github.com/shiyi-log/MTProxyL.git`
- 默认分支：`main`
- 当前本地与远端提交：`5aeb894beaa526911251f25327273c8bbf90dd08`
- 当前发布标签：`v1.6.9`
- 工作区：干净
- 已有 CI：面板静态检查/构建、面板发布、引擎/PQ/Nginx/WarpScout 构建
- 已有 Docker：`mtproxyl-panel/Dockerfile`、`mtproxyl-panel/docker-compose.yml`

## 设计边界

### 版本同步

每次执行前 `git fetch --prune origin`。如果 `origin/main` 前进且本地无冲突，只允许 fast-forward；不使用破坏性重置，不覆盖本地未提交内容。最终记录本地 HEAD、远端 HEAD 和标签状态。

### 中文化

默认用户路径采用简体中文，包括面板前端静态文案、安装器提示、Telegram Bot 菜单/错误消息、配置示例中的说明、默认中文文档和内置 HTML。保留 `.ru.md` 原始文档、协议/API 字段、命令、路径、服务名、版本、URL、用户输入占位符、动态后端值和必要的英文技术标识。只在本次触及的代码范围内同步翻译注释，不进行无边界的全仓库机器翻译。

### Docker CI

新增独立工作流，使用 `mtproxyl-panel/Dockerfile` 构建 `linux/amd64` 与 `linux/arm64`。Pull Request 只构建不推送；`main` 和版本标签构建并推送 GHCR。镜像使用提交 SHA、`latest`/分支和语义版本标签，启用 Buildx/GHA 缓存和 GitHub provenance，权限最小化为 `contents: read`、`packages: write`。不写入静态凭据。

## 验收标准

1. 远端更新时能安全 fast-forward；当前无新提交时不产生伪造版本变更。
2. 关键默认用户路径不再显示已知俄文文案；保留项能由技术标识或原文文件清单解释。
3. 中文文案不改变 callback data、API 字段、CLI 参数、路径、URL 或动态值。
4. Docker 工作流在 PR 上不推送，在 `main`/标签上使用 GHCR，并覆盖两种目标架构。
5. 本地静态检查、前端构建、Go 检查/测试、Bot 编译和 Docker 构建验证均有独立证据。
