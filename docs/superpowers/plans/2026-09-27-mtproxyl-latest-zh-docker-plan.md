# MTProxyL 最新同步、中文化与 Docker CI Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 同步远端最新版，继续完善默认用户路径的简体中文文案，并增加 PR/main/tag 分层的多架构 Docker GHCR CI。

**Architecture:** 保留当前 CLI、面板 API、Bot callback data 和 Dockerfile 接口，只替换默认用户路径的自然语言文案。新增独立 GitHub Actions 工作流复用现有面板 Dockerfile，PR 只验证构建，`main`/版本标签才推送 GHCR。

**Tech Stack:** Git、Bash、React/TypeScript/Vite、Go、Python/aiogram、Docker Buildx、GitHub Actions、GHCR。

**Spec:** `docs/superpowers/specs/2026-09-27-mtproxyl-latest-zh-docker-design.md`

## Global Constraints

- 保留 `.ru.md` 原始文档以及协议/API 字段、命令、路径、服务名、版本、URL、用户输入占位符和动态后端值。
- 不使用破坏性 Git 重置，不覆盖本地未提交改动，不把凭据写入仓库。
- PR 只构建不推送；`main`/版本标签才推送 GHCR。
- Docker 目标架构固定为 `linux/amd64` 与 `linux/arm64`。
- 每个验证类别单独报告，构建成功不等同于生产部署成功。

---

### Task 1: 同步远端版本并建立证据基线

**Files:**
- Modify: `.git/project-ledger.md`

**Interfaces:**
- Consumes: `origin/main`、当前 `main` 工作区。
- Produces: 可追溯的最终提交 SHA、标签和分支状态记录。

- [ ] **Step 1: Fetch and compare refs**

Run:

```bash
git status --short --branch
git fetch --prune origin
git rev-parse HEAD origin/main
git log --oneline --decorate HEAD..origin/main
```

Expected: 工作区无未授权改动；如果 `HEAD..origin/main` 有提交，记录提交列表并只执行 fast-forward。

- [ ] **Step 2: Fast-forward only when required**

Run only when the previous step reports new commits:

```bash
git merge --ff-only origin/main
```

Expected: 本地 `main` 与 `origin/main` 指向同一提交；存在冲突时停止并保留现场。

- [ ] **Step 3: Append the baseline result**

在 `.git/project-ledger.md` 追加本次远端读取、是否 fast-forward、SHA、标签、限制和下一步。不得写入 Token、Cookie、密码或私钥。

- [ ] **Step 4: Verify clean baseline**

Run:

```bash
git status --short --branch
git diff --exit-code
```

Expected: 进入修改前的可审计状态。

### Task 2: Translate default user-facing surfaces

**Files:**
- Modify: `mtproxyl-panel/frontend/src/components/*.tsx`
- Modify: `mtproxyl-panel/frontend/src/components/config/*.tsx`
- Modify: `mtproxyl-panel/frontend/src/components/layout/*.tsx`
- Modify: `mtproxyl-panel/frontend/src/pages/*.tsx`
- Modify: `mtproxyl-panel/frontend/src/pages/runtime/*.tsx`
- Modify: `mtproxyl-panel/frontend/src/lib/i18n.ts`
- Modify: `mtproxyl-panel/frontend/src/lib/telemetryLabels.ts`
- Modify: `mtproxyl-panel/install.sh`
- Modify: `mtproxyl-panel/config.example.toml`
- Modify: `mtproxyl-tgbot/bot/__main__.py`
- Modify: `mtproxyl-tgbot/bot/keyboards.py`
- Modify: `mtproxyl-tgbot/bot/ui.py`
- Modify: `mtproxyl-tgbot/bot/handlers_ops.py`
- Modify: `mtproxyl-tgbot/bot/handlers_users.py`
- Modify: `mtproxyl-tgbot/bot/notify.py`
- Modify: `templates_html/mekorunner.html`
- Modify: `README.md`
- Modify: `mtproxyl-panel/README.md`
- Modify: `CHANGELOG.md`

**Interfaces:**
- Consumes: 现有 React 组件、Bot callback data、MTProxyL CLI 输出和文档占位符。
- Produces: 同一行为和标识下的简体中文默认用户体验。

- [ ] **Step 1: Capture the translation baseline**

Run:

```bash
rg -n --glob '!*.ru.md' --glob '!node_modules/**' --glob '!dist/**' --glob '!package-lock.json' '[А-Яа-яЁё]{3,}' mtproxyl-panel mtproxyl-tgbot templates_html README.md CHANGELOG.md
```

Classify each match as user-visible copy, source comment, dynamic value, technical identifier, or intentionally preserved original text. Do not translate dynamic values or identifiers.

- [ ] **Step 2: Translate copy without changing interfaces**

Update fixed UI labels, installer `say`/`die` messages, Bot command descriptions/buttons/notices, configuration comments, and default Chinese documentation. Keep callback strings such as `m:status`, CLI commands, URLs, filenames, and placeholder syntax byte-for-byte unchanged.

- [ ] **Step 3: Preserve render and document structure**

Check Markdown fences/links and HTML tags while editing. Keep `.ru.md` files untouched and keep embedded game/protocol tokens unchanged unless they are clearly human-facing labels.

- [ ] **Step 4: Build and compile the changed surfaces**

Run:

```bash
npm --prefix mtproxyl-panel/frontend ci
npm --prefix mtproxyl-panel/frontend run build
python3 -m compileall -q mtproxyl-tgbot/bot
sh -n mtproxyl-panel/install.sh
```

Expected: all commands exit 0.

### Task 3: Add Docker Buildx/GHCR workflow

**Files:**
- Create: `.github/workflows/mtproxyl-panel-docker.yml`
- Modify: `mtproxyl-panel/README.md`
- Modify: `README.md`

**Interfaces:**
- Consumes: `mtproxyl-panel/Dockerfile`, `GITHUB_TOKEN`, GitHub event refs.
- Produces: `ghcr.io/shiyi-log/mtproxyl-panel` multi-architecture images and documented trigger/tag behavior.

- [ ] **Step 1: Add workflow metadata and least-privilege permissions**

Define `pull_request`, `push` for `main` and `v*` tags, and `workflow_dispatch`. Set `contents: read`; grant `packages: write` only to the build job.

- [ ] **Step 2: Add Buildx, metadata, login, cache, and build**

Use official Docker actions. Build `linux/amd64,linux/arm64` from `mtproxyl-panel`, use `TARGETARCH` already consumed by the Dockerfile, push only when the event is not a pull request, and tag SHA/branch/version consistently.

- [ ] **Step 3: Document image usage**

Document the GHCR image, PR/main/tag behavior, required `docker login ghcr.io`, and the existing read-only config volume. Do not place credentials or real host settings in examples.

- [ ] **Step 4: Validate workflow shape locally**

Run:

```bash
git diff --check
docker buildx version
docker buildx build --platform linux/amd64 --load --tag mtproxyl-panel:ci ./mtproxyl-panel
```

If Docker/Buildx is unavailable, record the check as blocked/not-run rather than claiming a successful image build.

### Task 4: Run full gates and close the ledger

**Files:**
- Modify: `.git/project-ledger.md`

**Interfaces:**
- Consumes: all changes from Tasks 1–3.
- Produces: separate static, frontend, Go, Bot, Docker, and documentation evidence.

- [ ] **Step 1: Run repository gates**

Run:

```bash
bash -n mtproxyl.sh install.sh lib/*.sh
gofmt -l mtproxyl-panel
go vet ./...
go test ./...
python3 -m compileall -q mtproxyl-tgbot/bot
```

Run Go commands from `mtproxyl-panel`.

- [ ] **Step 2: Re-scan untranslated default copy**

Run the scoped `rg` scan from Task 2 and inspect every remaining match. Record intentional technical identifiers and original-language files separately.

- [ ] **Step 3: Check the diff**

Run:

```bash
git diff --check
git status --short
git diff --stat
```

Expected: no whitespace errors, no secrets, and only files in the approved scope.

- [ ] **Step 4: Append completion evidence**

Append commands, exit codes, output summaries, unverified boundaries, reuse instructions, rollback (`git revert`/restore the changed files), and the next safe action to `.git/project-ledger.md`.
