#!/bin/bash
# ══════════════════════════════════════════════════════════════
#   OMARCHY ISO BUILD - Simple Podman (no sudo, rootless)
#   Uses archlinux/archiso with proper rootless setup
# ══════════════════════════════════════════════════════════════

set -euo pipefail

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

log() { echo -e "${GREEN}[BUILD]${NC} $1"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
error() { echo -e "${RED}[ERROR]${NC} $1"; }

# Check podman
command -v podman >/dev/null || { error "Install podman: sudo apt install podman"; exit 1; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUTPUT_DIR="${SCRIPT_DIR}/../omarchy-output"

mkdir -p "${OUTPUT_DIR}"

log "Omarchy ISO Build (rootless podman)"
log "Source: ${SCRIPT_DIR}"
log "Output: ${OUTPUT_DIR}"

# Enable lingering for rootless containers
loginctl enable-linger "$(whoami)" 2>/dev/null || true

# Clean
rm -rf /var/tmp/omarchy-iso-build "${SCRIPT_DIR}/work" "${SCRIPT_DIR}/out" 2>/dev/null || true

# Pull image
log "Pulling archlinux/archiso..."
podman pull docker.io/archlinux/archiso:latest

# Run build - the key is using --userns=keep-id and proper volume mounts
log "Building ISO (10-30 min)..."

podman run --rm \
    --userns=keep-id \
    --security-opt seccomp=unconfined \
    --cap-add=CAP_SYS_ADMIN \
    --cap-add=CAP_DAC_OVERRIDE \
    --cap-add=CAP_DAC_READ_SEARCH \
    -v "${SCRIPT_DIR}:/profile:ro" \
    -v "${OUTPUT_DIR}:/out" \
    -v "/var/tmp/omarchy-iso-build:/work" \
    docker.io/archlinux/archiso:latest \
    -v -w /work -o /out /profile

ISO_FILE=$(ls -1 "${OUTPUT_DIR}"/omarchy-*.iso 2>/dev/null | head -1)

if [ -f "${ISO_FILE}" ]; then
    SIZE=$(du -h "${ISO_FILE}" | cut -f1)
    SHA256=$(sha256sum "${ISO_FILE}" | cut -d' ' -f1)
    echo ""
    log "SUCCESS! ISO: ${ISO_FILE} (${SIZE})"
    log "SHA256: ${SHA256}"
    echo ""
    log "VirtualBox: Create VM → Arch Linux (64-bit) → 4GB RAM → Enable EFI + 3D → Attach ${ISO_FILE}"
else
    error "Build failed. Check output above."
    exit 1
fi