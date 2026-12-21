# AGENTS.md — `openRin/rin-template`

Zero-code starter template for deploying an OpenRin blog on Cloudflare Workers + D1 + Queues via a single `@openrin/preset-blog` dependency.

## Repository Layout & Commands

- Core files: `package.json`, `rin.config.ts`, `wrangler.jsonc`, `Dockerfile`, `docker-compose.yml`, `.dockerignore`, `.github/workflows/deploy.yml` (self-contained deploy workflow), `.github/workflows/sync-template.yml` (weekly & manual upstream template sync), `.gitignore` (plus `README.md`, `README_zh_CN.md`, `AGENTS.md`). Keep the template minimal — never add custom application source files or extra non-essential workflows.
- `bun run`: `dev` (`openrin dev`), `build` (`openrin build`), `start` (`openrin start`), `sync` (`openrin sync`), `deploy` (`openrin deploy`), `typecheck` (checks `rin.config.ts` via `tsc --noEmit`).

## Lockfile-Free Channel Upgrade Policy

- Keep this repository strictly lockfile-free: `bun.lock` and `bun.lockb` are gitignored and MUST NEVER be committed.
- `package.json` declares `"@openrin/preset-blog": "latest"`; at deploy time `.github/workflows/deploy.yml` rewrites the spec to the resolved channel/version, deletes any `bun.lock`, and runs `bun install --no-cache` so template forks upgrade cleanly without upstream merges.

## Upstream Template Sync Workflow (`sync-template.yml`)

- `.github/workflows/sync-template.yml` runs on `workflow_dispatch` and weekly (`0 4 * * 1`), guarded by `github.repository != 'openRin/rin-template'`.
- It syncs ONLY template-managed files (`package.json`, `.gitignore`, `Dockerfile`, `.dockerignore`, `.github/workflows/deploy.yml`, `.github/workflows/sync-template.yml`) and MUST NEVER overwrite user-owned files (`wrangler.jsonc`, `rin.config.ts`, `README*`).
- Uses `secrets.TEMPLATE_SYNC_TOKEN || github.token` to push `chore/sync-rin-template` and open/update a PR; when `.github/workflows/*.yml` changes and `GITHUB_TOKEN` lacks `workflow` scope, it gracefully falls back to opening/updating an issue with `git diff --stat` and local sync instructions (exiting 0).

## CI Guard (`openRin/rin-template`)

- `.github/workflows/deploy.yml` MUST preserve the `github.repository != 'openRin/rin-template'` guard on deploy and post-deploy smoke test steps; `.github/workflows/sync-template.yml` MUST preserve the `github.repository != 'openRin/rin-template'` job-level guard.
- Pushes to `openRin/rin-template` itself run `bun run typecheck` and `bun run build` verification only and never attempt Cloudflare deployment.

## Branching & Release Governance

- Maintain a single default branch (`main`).
- 2 primary npm dist-tag channels are supported in `RIN_VERSION` / `workflow_dispatch`: `release` (maps to `latest`; legacy `rc`/`alpha` resolve to `release`) and `nightly`, plus exact semver pins (e.g. `1.2.0`).
- `dev` (`openRin/sdk` + `openRin/Rin` `main` branches) is source-only and never published to npm; when `RIN_VERSION=dev` is selected, CI emits an instability/backup warning and builds all `@openrin/*` SDK and blog packages directly from `openRin/sdk` `main` and `openRin/Rin` `main` source tarballs (wired via `package.json` `overrides`). Removed channel `beta` MUST fail fast in CI with an actionable error.
- Commits: Conventional (`feat:`, `fix:`, `chore:`, `docs:`, `refactor:`, `test:`).
- Keep `README.md` and `README_zh_CN.md` in sync whenever workflow inputs, variables, channels, or starter files change.

## Issue & PR Fix Protocol

When fixing `#N`:
1. Keep changes strictly localized to the starter template files and bilingual READMEs.
2. Verify with `bun run typecheck && bun run build` (and confirm `git status` stays lockfile-free with no `bun.lock`/`node_modules`/`.rin` tracked).
3. Commit with `Fixes #N`, push `main`, and watch GitHub Actions until `conclusion: "success"`.
4. Comment on `#N` in `en_US` with the fix summary, verification evidence, commit SHA, and CI run link.
