# Motion Server from its GitHub release (no source needed): the linux-x64 build on a slim Debian.
#   docker build -t motion-server --build-arg VERSION=v0.2.0 .
#   docker run -it -p 25565:25565 -v motion-data:/data motion-server          # answer the EULA question yourself
#   docker run -d -p 25565:25565 -v motion-data:/data -e EULA=true motion-server  # or agree with EULA=true
FROM debian:12-slim
ARG VERSION=latest
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl jq unzip && rm -rf /var/lib/apt/lists/*
COPY pterodactyl/install.sh /tmp/install.sh
RUN SERVER_DIR=/opt/motion VERSION="$VERSION" bash /tmp/install.sh && rm -f /opt/motion/eula.txt /tmp/install.sh
ENV MC_CACHE_DIR=/data/cache
WORKDIR /data
VOLUME /data
EXPOSE 25565
STOPSIGNAL SIGTERM
ENTRYPOINT ["/opt/motion/motion-server", "--root", "/data"]
