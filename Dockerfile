# syntax=docker/dockerfile:1
# Prebuilt release binary — no Rust toolchain, no compile step.
#
# The upstream linux assets are built on ubuntu-latest and dynamically linked
# against glibc (they require GLIBC_2.39), so they CANNOT run on Alpine/musl:
# gcompat fails with "Error relocating: gnu_get_libc_version: symbol not found".
# The base therefore has to be glibc >= 2.39 — Debian 13 (trixie) or Ubuntu 24.04.
FROM debian:trixie-slim AS fetch
ARG VERSION=0.2.1
# Detect the build platform with uname instead of relying on TARGETARCH, which is
# only set by BuildKit — this keeps the same Dockerfile correct under the legacy
# builder too (arm64 hosts like an Oracle Ampere instance included).
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl \
 && rm -rf /var/lib/apt/lists/* \
 && case "$(uname -m)" in \
      x86_64|amd64) ASSET=vibe-proxy-x86_64-linux ;; \
      aarch64|arm64) ASSET=vibe-proxy-aarch64-linux ;; \
      *) echo "unsupported arch: $(uname -m)" >&2; exit 1 ;; \
    esac \
 && curl -fsSL -o /vibe-proxy \
      "https://github.com/pinion05/vibe-proxy/releases/download/v${VERSION}/${ASSET}" \
 && chmod 0755 /vibe-proxy \
 && /vibe-proxy --version

FROM debian:trixie-slim
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates libgcc-s1 \
 && rm -rf /var/lib/apt/lists/* \
 && useradd --uid 10001 --home-dir /data --shell /usr/sbin/nologin vibe \
 && mkdir -p /data && chown 10001:10001 /data

COPY --from=fetch /vibe-proxy /usr/local/bin/vibe-proxy

ENV HOME=/data \
    VIBE_PROXY_HOST=0.0.0.0 \
    PORT=8788

USER 10001:10001
EXPOSE 8788
VOLUME ["/data"]

ENTRYPOINT ["/usr/local/bin/vibe-proxy"]
CMD ["run"]
