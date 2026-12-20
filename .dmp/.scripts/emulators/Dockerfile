FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

# 1. Core QEMU (user-mode + system-mode for ARM, RISC-V, PPC, MIPS, m68k, SPARC, LoongArch, AVR, x86, Hexagon)
#    + Dedicated MCU simulators (simavr, mspdebug, sdcc-ucsim for 8051)
#    + SPIR-V tools & Mesa Lavapipe (CPU Vulkan software rasterizer/compute)
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates curl wget xz-utils unzip git python3 \
    qemu-user \
    qemu-system-x86 \
    qemu-system-arm \
    qemu-system-ppc \
    qemu-system-mips \
    qemu-system-sparc \
    qemu-system-misc \
    simavr \
    mspdebug \
    sdcc-ucsim \
    spirv-tools \
    mesa-vulkan-drivers \
    vulkan-tools \
    libpixman-1-0 libsdl2-2.0-0 libslirp0 libgcrypt20 libglib2.0-0 \
    && rm -rf /var/lib/apt/lists/*

# 2. Renode (Cortex-M, RISC-V 32, PPC e500/MPC860, MSP430)
ARG RENODE_VERSION=1.17.1
RUN curl -fsSL "https://github.com/renode/renode/releases/download/v${RENODE_VERSION}/renode_${RENODE_VERSION}_amd64.deb" -o /tmp/renode.deb \
    && apt-get update && apt-get install -y --no-install-recommends /tmp/renode.deb \
    && rm -f /tmp/renode.deb && rm -rf /var/lib/apt/lists/*

# 3. Espressif's QEMU fork (Xtensa ESP32 / ESP32-S3)
#    Fetches the latest linux-amd64 xtensa release tarball from espressif/qemu
RUN mkdir -p /opt/espressif-qemu && \
    ESP_QEMU_URL=$(curl -fsSL https://api.github.com/repos/espressif/qemu/releases/latest \
      | grep -oE 'https://[^"]+qemu-xtensa-softmmu[^"]+x86_64-linux-gnu\.tar\.xz' | head -n 1) && \
    curl -fsSL "$ESP_QEMU_URL" | tar -xJ -C /opt/espressif-qemu --strip-components=1

ENV PATH="/opt/espressif-qemu/bin:${PATH}"

WORKDIR /workspace
