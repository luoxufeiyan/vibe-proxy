# syntax=docker/dockerfile:1
# vibe-proxy container image — build from source (no async runtime, std sockets + rustls).
FROM rust:1-slim-bookworm AS build
WORKDIR /src
COPY Cargo.toml Cargo.lock ./
COPY src ./src
RUN cargo build --release --locked --bin vibe-proxy

FROM debian:bookworm-slim
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates \
 && rm -rf /var/lib/apt/lists/* \
 && useradd --uid 10001 --home-dir /data --shell /usr/sbin/nologin vibe \
 && mkdir -p /data && chown 10001:10001 /data

COPY --from=build /src/target/release/vibe-proxy /usr/local/bin/vibe-proxy

# Config/key/models cache live under $HOME/.config/vibe-proxy; mount /data to persist them.
ENV HOME=/data \
    VIBE_PROXY_HOST=0.0.0.0 \
    PORT=8788

USER 10001:10001
EXPOSE 8788
VOLUME ["/data"]

ENTRYPOINT ["/usr/local/bin/vibe-proxy"]
CMD ["run"]
