# OpenClaw assistant image: Node.js 24 + OpenClaw + the SearXNG search plugin.
FROM ubuntu:22.04
LABEL maintainer="OpenClaw Agent Assistant"
ENV DEBIAN_FRONTEND=noninteractive

# System dependencies
RUN apt-get update && apt-get install -y \
    curl \
    git \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Node.js 24 (OpenClaw requires Node 22.19+ or 24)
RUN curl -fsSL https://deb.nodesource.com/setup_24.x | bash - \
    && apt-get install -y nodejs \
    && rm -rf /var/lib/apt/lists/*

# OpenClaw + SearXNG plugin (installed at build time to avoid a runtime prompt)
RUN npm install -g openclaw@latest
RUN yes | openclaw plugins install @openclaw/searxng-plugin 2>/dev/null || true

WORKDIR /app
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

CMD ["/entrypoint.sh"]
