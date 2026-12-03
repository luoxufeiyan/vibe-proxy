# syntax=docker/dockerfile:1
#
# Uses the prebuilt release binary — no Rust toolchain and no compile step.
#
# The linux release assets are glibc-linked (they need GLIBC_2.39), so the base
# image is Debian 13 (glibc 2.41) rather than Alpine: under musl/gcompat the
# binary fails to relocate ("gnu_get_libc_version: symbol not found").
FROM debian:trixie-slim AS fetch
ARG VERSION=
COPY Cargo.toml /tmp/Cargo.toml
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl \
 && rm -rf /var/lib/apt/lists/* \
 && VERSION="${VERSION:-$(sed -n 's/^version = "\(.*\)"/\1/p' /tmp/Cargo.toml | head -n1)}" \
 && case "$(uname -m)" in \
      x86_64|amd64) ASSET=vibe-proxy-x86_64-linux ;; \
      aarch64|arm64) ASSET=vibe-proxy-aarch64-linux ;; \
      *) echo "unsupported architecture: $(uname -m)" >&2; exit 1 ;; \
    esac \
 && echo "fetching vibe-proxy v${VERSION} (${ASSET})" \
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

# The key and the model cache live in $HOME/.config/vibe-proxy; mount /data to keep them.
ENV HOME=/data \
    VIBE_PROXY_HOST=0.0.0.0 \
    PORT=8788

USER 10001:10001
EXPOSE 8788
VOLUME ["/data"]

ENTRYPOINT ["/usr/local/bin/vibe-proxy"]
CMD ["run"]
