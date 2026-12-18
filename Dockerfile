# syntax=docker/dockerfile:1

FROM oven/bun:1.4.5-slim AS builder
WORKDIR /app

# Optional release channel ("release", "rc", "alpha", "nightly") or exact semver pin (e.g. "1.0.2")
ARG RIN_VERSION=""

COPY package.json ./
RUN if [ -n "${RIN_VERSION}" ]; then \
      bun -e 'const spec = process.env.RIN_VERSION === "release" ? "latest" : process.env.RIN_VERSION; const pkg = JSON.parse(await Bun.file("package.json").text()); pkg.dependencies["@openrin/preset-blog"] = spec; await Bun.write("package.json", JSON.stringify(pkg, null, 2) + "\n");'; \
    fi && \
    bun install --no-cache

# Optional comma- or newline-separated extra plugins bundled at build time
ARG RIN_PLUGINS=""

COPY . .
RUN RIN_PLUGINS="${RIN_PLUGINS}" bun run build

FROM oven/bun:1.4.5-slim AS runtime
WORKDIR /app

ENV NODE_ENV=production \
    HOST=0.0.0.0 \
    PORT=3000 \
    DATA_DIR=/data \
    LOCAL_BUCKET=true

RUN mkdir -p /data && chown -R bun:bun /app /data

COPY --from=builder --chown=bun:bun /app/package.json ./
COPY --from=builder --chown=bun:bun /app/rin.config.ts ./
COPY --from=builder --chown=bun:bun /app/wrangler.jsonc ./
COPY --from=builder --chown=bun:bun /app/node_modules ./node_modules
COPY --from=builder --chown=bun:bun /app/.rin/dist ./.rin/dist

USER bun

VOLUME ["/data"]
EXPOSE 3000

HEALTHCHECK --interval=30s --timeout=5s --start-period=15s --retries=3 \
  CMD bun -e 'const r = await fetch("http://127.0.0.1:3000/api/v1/health"); if (!r.ok) process.exit(1);'

CMD ["bun", "run", "start", "--", "--host", "0.0.0.0", "--port", "3000", "--data-dir", "/data"]
