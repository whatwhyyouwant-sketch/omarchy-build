#!/bin/bash
# ══════════════════════════════════════════════════════════════
#   OMARCHY ISO BUILD - PODMAN VERSION (Works from Kali/Debian)
#   Uses Arch Linux container to build ISO, outputs to host
# ══════════════════════════════════════════════════════════════

set -euo pipefail

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

log() { echo -e "${GREEN}[BUILD]${NC} $1"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
error() { echo -e "${RED}[ERROR]${NC} $1"; }
info() { echo -e "${BLUE}[INFO]${NC} $1"; }

# Check Podman
if ! command -v podman &>/dev/null; then
    error "Podman not installed. Install with: sudo apt update && sudo apt install podman"
    exit 1
fi

# Paths
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUTPUT_DIR="${SCRIPT_DIR}/../omarchy-output"

log "Omarchy ISO Podman Build"
log "Source: ${SCRIPT_DIR}"
log "Output: ${OUTPUT_DIR}"

# Create output directory
mkdir -p "${OUTPUT_DIR}"

# Clean previous build
log "Cleaning previous build artifacts..."
sudo rm -rf /var/tmp/omarchy-iso-build 2>/dev/null || true
rm -rf "${SCRIPT_DIR}/work" 2>/dev/null || true
rm -rf "${SCRIPT_DIR}/out" 2>/dev/null || true

# Build container image with archiso
log "Building container build environment..."
cat > /tmp/Containerfile.omarchy << 'CONTAINER_EOF'
FROM archlinux:base-devel

# Install archiso and build tools
RUN pacman -Sy --noconfirm archiso git base-devel

WORKDIR /build
CONTAINER_EOF

podman build -t omarchy-builder -f /tmp/Containerfile.omarchy /tmp >/dev/null 2>&1
log "Container image ready"

# Run build in container as root with all privileges
log "Starting ISO build in Arch container (this takes 10-30 minutes)..."
log "Output will appear below:"

podman run --rm \
    --privileged \
    --security-opt seccomp=unconfined \
    --cap-add=ALL \
    -v "${SCRIPT_DIR}:/build/profile:ro,Z" \
    -v "${OUTPUT_DIR}:/build/out:Z" \
    -v "/var/tmp/omarchy-iso-build:/build/work:Z" \
    omarchy-builder \
    bash -c "
        set -e
        cd /build
        mkdir -p work out
        cp -r profile/* work/
        cd work
        mkarchiso -v -w /build/work -o /build/out /build/profile
    "

# Check result
ISO_FILE=$(ls -1 "${OUTPUT_DIR}"/omarchy-*.iso 2>/dev/null | head -1)

if [ -n "${ISO_FILE}" ] && [ -f "${ISO_FILE}" ]; then
    SIZE=$(du -h "${ISO_FILE}" | cut -f1)
    SHA256=$(sha256sum "${ISO_FILE}" | cut -d' ' -f1)

    echo ""
    log "══════════════════════════════════════════════════════════════"
    log "  BUILD SUCCESSFUL!"
    log "══════════════════════════════════════════════════════════════"
    log "ISO Location: ${ISO_FILE}"
    log "Size: ${SIZE}"
    log "SHA256: ${SHA256}"
    log ""
    log "To test in VirtualBox:"
    log "  1. Create VM: Linux / Arch Linux (64-bit)"
    log "  2. RAM: 4096 MB, Disk: 20 GB VDI"
    log "  3. Enable EFI, 128MB Video, 3D Acceleration"
    log "  4. Attach ISO: ${ISO_FILE}"
    log "  5. Boot → Select 'Omarchy Linux (Live)'"
    log ""
    log "To write to USB for Dell 5537:"
    log "  sudo dd if=${ISO_FILE} of=/dev/sdX bs=4M status=progress && sync"
else
    error "Build failed - no ISO found in ${OUTPUT_DIR}"
    ls -la "${OUTPUT_DIR}"
    exit 1
fi