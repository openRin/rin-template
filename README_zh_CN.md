# OpenRin 博客零代码启动模板

[English](./README.md) | 简体中文

零代码启动的 [OpenRin](https://github.com/openRin/Rin) 博客模板：基于单个 [`@openrin/preset-blog`](https://www.npmjs.com/package/@openrin/preset-blog) 依赖，支持自动部署至 Cloudflare Workers + D1 + Queues，也支持通过 Docker / Bun 直接自托管在任意 VPS 上，并按发布频道自动升级。

## 仓库结构

- `package.json` — 仅声明 `@openrin/preset-blog` 单一依赖及 `dev` / `build` / `start` / `sync` / `deploy` / `typecheck` 脚本。
- `rin.config.ts` — 通过 `defineBlogAppConfig()` 启用官方博客预设。
- `wrangler.jsonc` — Cloudflare Workers、D1（`DB`）与 Queue（`TASK_QUEUE`）基础配置。
- `Dockerfile`、`docker-compose.yml`、`.dockerignore` — 精简的多阶段 Bun 容器构建配置，用于 VPS 自托管部署。
- `.github/workflows/deploy.yml` — 独立的 GitHub Actions 自动构建、数据库迁移、部署与冒烟检查工作流。
- `.github/workflows/sync-template.yml` — 每周定时或手动触发的上游模板同步工作流，仅同步模板托管文件，不会覆盖你的 `wrangler.jsonc` 或 `rin.config.ts`。
- `.gitignore` — 忽略本地依赖、构建产物、锁文件、本地 `./data` 数据目录与环境变量。

## 快速开始

1. 点击右上角 **Use this template → Create a new repository** 创建属于你的博客仓库。
2. 在 Cloudflare Dashboard 创建 API Token，并勾选以下权限：
   - **Account → Workers Scripts → Edit**
   - **Account → D1 → Edit**
   - **Account → Queues → Edit**
   - **Account → Account Settings → Read**
3. 在新建的 GitHub 仓库中进入 **Settings → Secrets and variables → Actions → Secrets**，添加：
   - `CLOUDFLARE_API_TOKEN`
   - `CLOUDFLARE_ACCOUNT_ID`
4. 打开仓库的 **Actions** 页面，运行 **Deploy OpenRin Blog**（或向 `main` 分支推送提交）。
5. 部署完成后，访问 `https://<worker>.<subdomain>.workers.dev/admin/setup` 完成站点初始化（实际的完整 `*.workers.dev` 地址会打印在 GitHub Actions 部署日志末尾，也可在 **Cloudflare 控制台 → Workers & Pages** 中直接查看）。

> **提示：** 如需绑定自定义域名并启用静态页面加速，请为 API Token 追加 Account 级 `Workers R2 Storage: Edit` 及 Zone 级 `Zone: Read`、`Workers Routes: Edit`、`Transform Rules: Edit`、`Cache Rules: Edit` 权限，在 **Actions → Variables** 中添加 `SITE_DOMAIN=blog.example.com` 后重新运行部署工作流即可。

## 发布频道与自动升级（`RIN_VERSION`）

部署时 `.github/workflows/deploy.yml` 会读取仓库变量 `RIN_VERSION`（**Actions → Variables**）或手动触发时的 `version` 参数，自动安装对应频道或版本的 `@openrin/preset-blog`（`dev` 频道会从 `openRin/sdk` 与 `openRin/Rin` `main` 源码直接构建），无需同步上游仓库。配置 GitHub 部署连接后，也可以直接在 **管理后台 → 插件与更新** 中一键切换频道并触发升级。

| `RIN_VERSION` 取值 | 来源 / npm Tag | 适用场景 |
| :--- | :--- | :--- |
| `release`（默认） | npm `latest` | 生产博客站点（跟随正式稳定版；历史 `rc`、`alpha` 自动映射到 `release`） |
| `nightly` | npm `nightly` | 每日自动构建快照（UTC 01:30） |
| `dev` | 源码构建（`openRin/sdk` + `openRin/Rin` `main` 分支） | 仅用于前沿测试（不发布到 npm；存在不稳定风险，切换前请务必备份 D1 数据，不建议用于生产环境） |
| `1.0.0` / `1.0.1` | 精确 npm 版本号 | 需要完全冻结依赖版本时使用 |

> **警告：** `dev` 频道不发布到 npm。当 `RIN_VERSION=dev` 时，CI 会直接拉取 `openRin/sdk` 与 `openRin/Rin` `main` 分支源码，在流水线中构建全部 `@openrin/*` SDK 与内置博客包并完成安装。`main` 分支可能包含破坏性改动或不稳定变更，切换前请务必备份 D1 数据库，且不建议在生产站点使用。

如需每周自动跟随频道升级，可取消 `.github/workflows/deploy.yml` 中 `schedule` 定时触发器的注释。

## 同步上游模板更新

`.github/workflows/sync-template.yml` 每周（周一 UTC 04:00）自动检查 `openRin/rin-template` 更新，也可随时在 **Actions → Sync Upstream Template → Run workflow** 中一键手动触发：

- 仅同步模板托管文件（`package.json`、`.gitignore`、`Dockerfile`、`.dockerignore`、`.github/workflows/deploy.yml`、`.github/workflows/sync-template.yml`），**绝不**覆盖你的 `wrangler.jsonc`、`rin.config.ts` 或 `README*`。
- 检测到更新时自动创建或更新 Pull Request（`chore/sync-rin-template`）。
- 由于 GitHub 默认的 `GITHUB_TOKEN` 无权修改 `.github/workflows/` 下的文件，当包含工作流变更时会自动回退为创建/更新一个 GitHub Issue，附上变更摘要与一键复制的本地同步命令；如需全自动创建工作流 PR，可在 **Actions → Secrets** 中可选配置带 `workflow` 权限的 PAT 为 `TEMPLATE_SYNC_TOKEN`。

### 自动合并PR

>[!important]
>已包含自动校验，如果非代码所有者创建的PR不会自动合并，避免公开仓库被植入病毒PR，请放心使用！
>
>Sync Upstream Template创建的PR是以提供的PAT用户身份创建的，请使用仓库所有者的PAT以确保自动合并正常运行.

**第一步**：按照上方指引创建PAT并写入Secrets

**第二步**：开启自动合并与 Actions 审批权限

1. 点击仓库顶部 Settings > General。
2. 向下滚动到 Pull requests 区域，勾选 Allow auto-merge（仓库必须是Public才能打开这个选项）。
3. 接着点击左侧 Actions > General。
4. 向下滚动到最底部的 Workflow permissions，选择 *Read and write permissions*，勾选 *Allow GitHub Actions to create and approve pull requests*，点击 Save 保存。

**第三步**：配置分支规则集（为了让审批能自动触发）

1. 点击仓库顶部 Settings >  Rules > Rulesets >  New ruleset >  New branch ruleset。
2. Ruleset Name 随便填。
3. Enforcement status 选择 Active（激活）。
4. Target branches：点击 Add target > 点击 Include default branch。
5. Bypass list：保持空列表（确保你的账号和 Admin 都不在里面）。
6. Branch rules：
	- 勾选 Require a pull request before merging。
	- 展开后将 Required approvals 设为 1。
7. 滚动到页面最底部，点击绿色按钮 Create 保存。
#### 验证合并效果
手动修改deploy.yml的内容，运行Action：**Sync Upstream Template**，等待其创建PR，创建完成后**Auto Merge PR**会自动运行，如果配置正确，等待执行完毕，刷新PR列表会发现PR已自动合并，deploy.yml已恢复原状，证明可以正常自动更新。

## 从 Rin v0.3.x 升级

如果你正在迁移现有的 Rin v0.3.x 站点，请参阅 [Rin v0.3.x → v1 迁移指南](https://docs.openrin.org/guide/migration-v0)。

## 扩展插件（`RIN_PLUGINS`）

在 **Actions → Variables** 中配置 `RIN_PLUGINS`（多个插件用逗号或换行分隔），即可在构建时自动打包外部或官方独立插件，例如：

```text
openRin/plugin-db-migrator#main
```

保存后重新运行部署工作流即可生效（也可在 **管理后台 → 插件与更新** 中可视化管理）。

## 可选仓库变量（`Actions → Variables`）

| 变量名 | 说明 |
| :--- | :--- |
| `RIN_VERSION` | 发布频道（`release`、`nightly`、`dev`；历史 `rc`、`alpha` 自动映射到 `release`）或精确版本号（如 `1.2.0`） |
| `RIN_PLUGINS` | 构建时额外打包的 GitHub / npm 插件列表 |
| `SITE_DOMAIN` | 自定义域名，设置后自动配置静态页面加速（如 `blog.example.com`） |
| `WORKER_NAME` | 覆盖 Worker 名称（默认取 `wrangler.jsonc` 中的 `rin-blog`） |
| `DB_NAME` | 覆盖 D1 数据库名称（默认取 `wrangler.jsonc` 中的 `rin-blog`） |
| `D1_LOCATION` | 新建 D1 数据库的地区提示（`apac`、`wnam`、`enam`、`weur`、`eeur`、`oc`，默认 `apac`） |
| `QUEUE_NAME` | 覆盖 Cloudflare Queue 队列名（默认 `rin-blog-tasks`） |
| `WORKER_CRONS` | 使用逗号分隔的 Cron 表达式覆盖 Worker 定时触发器（默认 `0 * * * *`，用于每小时统计压缩、会话清理与友链健康检查），或设为 `off` / `none` / `false` 以在 Cloudflare 免费套餐 Cron 配额已满时禁用 |

## VPS 自托管部署（Docker / Bun）

如果你希望将博客部署在自己的 Linux VPS 上而非 Cloudflare，可以直接使用 `openrin start` 运行**与 Cloudflare Workers 完全一致的构建产物与插件体系**（内置 Bun SQLite D1 适配层、进程内任务队列、本地磁盘 R2 模拟与定时任务调度器），无需任何代码分叉即可与 Workers 部署保持一致体验。

### Docker Compose 快速启动

```bash
git clone https://github.com/openRin/rin-template.git my-rin-blog && cd my-rin-blog
mkdir -p data && SITE_ORIGIN=https://blog.example.com docker compose up -d --build
# 使用 Caddy / Nginx / Traefik 将 HTTPS 域名反向代理至 http://127.0.0.1:3000，随后访问 https://blog.example.com/admin/setup 完成初始化
```

- **SQLite 数据持久化（`./data`）**：全部文章、评论与站点配置均保存在 `./data/rin.sqlite`（开启 WAL 模式，启动时自动执行数据库迁移），备份 `./data` 目录即可备份整站。容器以非 root 用户 `bun`（UID `1000`）运行；若 `./data` 由 Docker 自动以 `root` 创建，可执行 `chown -R 1000:1000 data`。
- **媒体存储（本地磁盘 vs. 外部 S3 / MinIO / R2）**：默认开启 `LOCAL_BUCKET=true`，上传的媒体文件直接保存在 `./data/bucket/`；如需改用 MinIO、AWS S3、Cloudflare R2 等外部对象存储，将 `LOCAL_BUCKET=false` 并在 **管理后台 → 设置** 中配置对象存储参数即可。
- **反向代理与 `SITE_ORIGIN`**：默认仅绑定宿主机 `127.0.0.1:3000`（可通过 `RIN_BIND` / `RIN_PORT` 调整），建议使用 Caddy、Nginx 或 Traefik 反代该端口并启用 HTTPS，同时设置 `SITE_ORIGIN=https://blog.example.com`，确保站点 Canonical URL、RSS / Sitemap、OAuth 回调与通知链接使用正确的公网域名。
- **升级与扩展插件**：重新执行 `docker compose up -d --build` 即可拉取最新 `@openrin/preset-blog`（也可通过 `RIN_VERSION=nightly` 或 `RIN_PLUGINS="openRin/plugin-db-migrator#main"` 指定频道与扩展插件）。

### 直接使用 Bun 运行（无需 Docker）

```bash
bun install
bun run build
SITE_ORIGIN=https://blog.example.com bun run start -- --host 127.0.0.1 --port 3000 --data-dir ./data
```

## 本地开发

```bash
bun install
bun run dev      # 启动本地 Worker 与管理后台开发服务器
bun run build    # 执行生产构建，输出至 .rin/dist/
bun run start    # 使用 Bun + SQLite（./data）在本地运行生产构建产物
bun run deploy   # 自动初始化 D1/Queue、执行迁移并部署到 Cloudflare
```

完整使用文档请参阅 [openRin/Rin](https://github.com/openRin/Rin)。
