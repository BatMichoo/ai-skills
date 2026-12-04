---
name: docker-image-best-practices
description: Use when writing, reviewing, or optimizing a Dockerfile, or when a Docker image is too large, rebuilds slowly, leaks secrets or .env files, runs as root, or takes ~10 seconds to stop on docker stop / SIGTERM.
---

# Docker Image Best Practices

## Overview

Two rules explain nearly every Dockerfile problem:

1. **Layers only add.** Each instruction that changes files saves a new layer. Deleting a file in a later layer hides it; the bytes stay in the earlier layer, still counted in size and still readable by anyone who unpacks the image.
2. **One change rebuilds everything below it.** The build cache reuses a layer while its instruction and inputs are unchanged. The first changed instruction is rebuilt, along with every instruction after it in that stage.

Every fix below follows from one of these.

## Checklist

Apply in this order when writing or reviewing a Dockerfile.

| # | Rule | Fixes |
|---|------|-------|
| 1 | `.dockerignore` excludes `.git`, logs, test output, editor files, `.env*`, `node_modules`, build output | Bloat, leaked local secrets, cache busting from irrelevant files |
| 2 | Copy dependency manifests first, install deps, then copy source | Every source edit re-downloading all deps |
| 3 | `apt-get update && apt-get install -y --no-install-recommends ... && rm -rf /var/lib/apt/lists/*` in **one** `RUN` | Package list baked into a layer; stale cached package index |
| 4 | Install only what the app needs at runtime: no editors, `htop`, DB clients "for debugging" | Size, attack surface |
| 5 | Multi-stage build: compile in a full image, ship from `scratch` / distroless / slim | Compiler, sources, deps in shipped image |
| 6 | Build-time secrets via `RUN --mount=type=secret`, never `COPY`, `ARG` or `ENV` | Secrets readable from layers or `docker history` |
| 7 | `USER <numeric uid>` (e.g. `65532`) in the final stage | Process runs as root |
| 8 | Exec-form `CMD ["/app/server"]` / `ENTRYPOINT [...]` | Shell is PID 1, SIGTERM never reaches app, `docker stop` waits 10s then SIGKILLs |
| 9 | Pin base by digest **plus** Renovate/Dependabot; rebuild regularly; scan with Docker Scout or Trivy | Drifting tags vs. missing security fixes |

## Example: Go service, 1.1 GB to under 8 MB

```dockerfile
# syntax=docker/dockerfile:1
FROM golang:1.23@sha256:<digest> AS build
WORKDIR /src
# Rule 2: manifests first, so source edits reuse the download layer
COPY go.mod go.sum ./
RUN --mount=type=cache,target=/go/pkg/mod go mod download
# Rule 6: secret exists only while this one RUN executes
RUN --mount=type=secret,id=netrc,target=/root/.netrc go mod download
COPY . .
# CGO off = static binary that needs no libc, so it can run on scratch
RUN --mount=type=cache,target=/root/.cache/go-build \
    CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /out/server .

FROM scratch
# Needed for outbound HTTPS. Add /usr/share/zoneinfo too if the app loads time zones.
COPY --from=build /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/
COPY --from=build /out/server /server
USER 65532:65532
ENTRYPOINT ["/server"]
```

Build with: `docker build --secret id=netrc,src=$HOME/.netrc -t app .`

## Choosing a base image

| Base | Contents | Use when |
|------|----------|----------|
| Full (`golang`, `node`, `python`) | Distro plus compilers and tools | Build stage only |
| `-slim` | Debian with extras removed | Runtime needs glibc and a package manager |
| `-alpine` | musl-based, a few MB | Small runtime and musl is acceptable. Check native deps first: musl breaks some prebuilt Python wheels and glibc-only binaries |
| Distroless (`gcr.io/distroless/static`, `base`, `nodejs`, `python3`) | Runtime only, no shell; ships CA certs, tzdata and a `nonroot` (65532) user | Default runtime choice for interpreted or dynamically linked apps |
| `scratch` | Empty | Fully static binaries (Go with `CGO_ENABLED=0`, Rust musl). You must copy in CA certs, tzdata and any other needed files |

Node and Python cannot reach a few MB because the final stage still needs the runtime. Multi-stage still removes build tools and dev deps, and the drop is usually large.

## Common mistakes

- **`RUN rm secret.txt` after `COPY secret.txt`.** The file is still in the earlier layer. Exclude it with `.dockerignore`, or use a secret mount.
- **`ARG TOKEN` / `ENV TOKEN`.** Values are visible in `docker history` and image metadata.
- **Treating a leaked secret as fixed by the Dockerfile change.** Anyone who pulled the image still has the secret. Rotate it.
- **`RUN apt-get update` on its own line.** That layer is cached forever, so later installs use a stale index.
- **Cleanup in a separate `RUN`.** Saves nothing, because of rule 1.
- **`COPY . .` before dependency install.** Every source edit busts the dependency cache.
- **Shell-form `CMD ./server`.** `/bin/sh -c` becomes PID 1 and does not forward SIGTERM.
- **Exec form with an app that ignores SIGTERM.** Exec form only delivers the signal. As PID 1 the kernel applies no default signal action, so the app must install a SIGTERM handler. Go's runtime exits on SIGTERM; Node and Python need an explicit handler, or run with `docker run --init` / `tini`. To finish in-flight requests, the app must shut down gracefully (for example Go's `http.Server.Shutdown`).
- **Named user on scratch.** Scratch has no `/etc/passwd`, so use a numeric `USER`. Numeric UIDs also satisfy Kubernetes `runAsNonRoot`.
- **Digest pin without an updater.** The build becomes reproducible but stops getting security fixes.

## Verifying

- `docker images <name>` / `docker history <name>` show size per layer and expose `ARG`/`ENV` values.
- `docker run --rm --entrypoint id <image>` shows the UID (only on images with a shell).
- `time docker stop <container>` should take about 1 second, not about 11.
- `docker scout cves <image>` or `trivy image <image>`.
