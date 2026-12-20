# syntax=docker/dockerfile:1

FROM oven/bun:1.4.5-slim AS builder
WORKDIR /app

# Optional release channel ("release", "rc", "nightly"; legacy "alpha" maps to "rc") or exact semver pin (e.g. "1.0.2")
ARG RIN_VERSION=""

COPY package.json ./
RUN if [ -n "${RIN_VERSION}" ]; then \
      bun -e 'const v = (process.env.RIN_VERSION || "").trim(); if (v === "beta" || v === "dev") { console.error(`Unsupported Docker RIN_VERSION "${v}". Use release, rc, nightly, or an exact npm semver pin.`); process.exit(1); } if (v === "alpha") console.log("Notice: channel alpha has been merged into rc; resolving to rc."); const spec = v === "release" ? "latest" : v === "alpha" ? "rc" : v; const pkg = JSON.parse(await Bun.file("package.json").text()); pkg.dependencies["@openrin/preset-blog"] = spec; await Bun.write("package.json", JSON.stringify(pkg, null, 2) + "\n");'; \
    fi && \
    bun install --no-cache

# Optional comma- or newline-separated extra plugins bundled at build time
ARG RIN_PLUGINS=""

COPY rin.config.ts wrangler.jsonc ./
RUN RIN_PLUGINS="${RIN_PLUGINS}" bun run build && \
    rm -rf \
      node_modules/wrangler \
      node_modules/miniflare \
      node_modules/workerd \
      node_modules/@cloudflare/workerd* \
      node_modules/.bun/wrangler@* \
      node_modules/.bun/miniflare@* \
      node_modules/.bun/workerd@* \
      node_modules/.bun/@cloudflare+workerd*

FROM oven/bun:1.4.5-slim AS runtime
WORKDIR /app

ENV NODE_ENV=production \
    HOST=0.0.0.0 \
    PORT=3000 \
    DATA_DIR=/data \
    LOCAL_BUCKET=true

RUN mkdir -p /data && chown bun:bun /app /data

COPY --from=builder --chown=bun:bun /app/package.json ./
COPY --from=builder --chown=bun:bun /app/rin.config.ts ./
COPY --from=builder --chown=bun:bun /app/wrangler.jsonc ./
COPY --from=builder --chown=bun:bun /app/node_modules ./node_modules
COPY --from=builder --chown=bun:bun /app/.rin/dist ./.rin/dist

USER bun

VOLUME ["/data"]
EXPOSE 3000

HEALTHCHECK --interval=30s --timeout=5s --start-period=15s --retries=3 \
  CMD bun -e 'const r = await fetch("http://127.0.0.1:" + (process.env.PORT || 3000) + "/api/v1/health"); if (!r.ok) process.exit(1);'

CMD ["bun", "./node_modules/.bin/openrin", "start"]
