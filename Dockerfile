# herdr-core publishes no container image, see: https://github.com/herdrdev/herdr-core
# this installs the static release binary, checked against the checksums of its release manifest:
# https://releases.herdr.dev/core/0.1.23/manifest.json
# the Node.js LTS image, current agent CLIs like Claude Code need Node.js 22 or newer
FROM node:26.15.0-trixie-slim

ARG HC_VERSION=0.1.23
ARG HC_SHA256_AARCH64=7ea2d4a3ed1d5b8b93331f72666aabf6e219dc73c1791a84ab4ff4a6ef93483d
ARG HC_SHA256_X86_64=c2779a183d8dae5183e08a3492b7fcb24e95d5da26386428365a884a9c02066d

# tools a coding agent usually needs, python to install agent CLIs
RUN apt-get update && \
    apt-get install -y --no-install-recommends bash ca-certificates curl git less openssh-client procps python3 ripgrep tini unzip && \
    rm -rf /var/lib/apt/lists/*

RUN arch="$(uname -m)" && \
    case "$arch" in \
      aarch64) sha="$HC_SHA256_AARCH64" ;; \
      x86_64) sha="$HC_SHA256_X86_64" ;; \
      *) echo "no herdr-core build for $arch" >&2; exit 1 ;; \
    esac && \
    curl -fsSL "https://releases.herdr.dev/core/$HC_VERSION/herdr-core-linux-$arch.tar.gz" -o /tmp/hc.tar.gz && \
    echo "$sha  /tmp/hc.tar.gz" | sha256sum -c - && \
    tar -xzf /tmp/hc.tar.gz -C /tmp herdr-core && \
    install -m 755 /tmp/herdr-core /usr/local/bin/herdr-core && \
    ln -s herdr-core /usr/local/bin/hc && \
    rm /tmp/hc.tar.gz /tmp/herdr-core

# core must not run as root, it gives its clients the access of its account
# the node image already has a user with uid 1000, replace it with herdr
RUN userdel -r node && \
    useradd -m -u 1000 -s /bin/bash herdr

COPY entrypoint.sh /usr/local/bin/entrypoint.sh

ENV HOME=/home/herdr
# hc copies newer builds to ~/.local/bin, agent CLIs installed with npm go there as well
ENV NPM_CONFIG_PREFIX=/home/herdr/.local
ENV PATH="/home/herdr/.local/bin:$PATH"
# the socket lives outside the persistent home, so no stale socket survives a restart
ENV XDG_RUNTIME_DIR=/tmp/herdr-runtime

USER herdr
WORKDIR /home/herdr

ENTRYPOINT ["tini", "--", "sh", "/usr/local/bin/entrypoint.sh"]
