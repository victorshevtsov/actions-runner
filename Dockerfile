# ================================================
# GitHub Actions Runner image for Actions Runner Controller
# ================================================
# Pin a specific runner version for reproducibility
# Check latest: https://github.com/actions/runner/pkgs/container/actions-runner
FROM ghcr.io/actions/actions-runner:2.334.0

# Switch to root for installation
USER root

# === System dependencies ===
RUN apt-get update && apt-get install -y --no-install-recommends \
  curl \
  git \
  jq \
  unzip \
  wget \
  build-essential \
  pkg-config \
  libssl-dev \
  # Python build dependencies
  python3 \
  python3-pip \
  python3-venv \
  python3-dev \
  # Node.js common needs
  ca-certificates \
  && rm -rf /var/lib/apt/lists/* \
  && apt-get clean

# === Node.js (latest LTS via NodeSource or direct) ===
# Option 1: Use NodeSource for latest LTS (recommended)
ARG NODE_MAJOR=22
RUN curl -fsSL https://deb.nodesource.com/setup_${NODE_MAJOR}.x | bash - \
  && apt-get install -y nodejs \
  && rm -rf /var/lib/apt/lists/* \
  && npm install -g yarn pnpm

# === Python tooling ===
RUN python3 -m pip install --no-cache-dir --break-system-packages \
  pipx \
  poetry \
  && pipx ensurepath

# === Rust (via rustup) ===
ENV RUSTUP_HOME=/usr/local/rustup \
  CARGO_HOME=/usr/local/cargo \
  PATH=/usr/local/cargo/bin:${PATH}

RUN curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --default-toolchain stable \
  && rustup component add rustfmt clippy \
  && rustup target add wasm32-unknown-unknown \
  && chmod -R 755 $CARGO_HOME \
  && chown -R runner:runner $CARGO_HOME

# Optional: Pre-warm common crates (speeds up first builds)
RUN cargo install cargo-binstall \
  && cargo binstall -y cargo-cache cargo-watch

# Create tool cache directory (helps with setup-* actions)
RUN mkdir -p /opt/hostedtoolcache \
  && chown -R runner:runner /opt/hostedtoolcache

# Environment for tool cache
ENV RUNNER_TOOL_CACHE=/opt/hostedtoolcache

# Switch back to non-root runner user
USER runner

# Verify installations (optional, for build-time check)
RUN node --version \
  && npm --version \
  && python3 --version \
  && rustc --version \
  && cargo --version
