#!/bin/bash
# ══════════════════════════════════════════════════════════════
#   OMARCHY ISO BUILD SCRIPT
#   Builds a bootable ISO for VirtualBox / USB
# ══════════════════════════════════════════════════════════════

set -euo pipefail

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

log() { echo -e "${GREEN}[BUILD]${NC} $1"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
error() { echo -e "${RED}[ERROR]${NC} $1"; }

# Check root
[[ $EUID -ne 0 ]] && { error "Must run as root"; exit 1; }

# Install archiso if needed
if ! command -v mkarchiso &>/dev/null; then
    log "Installing archiso..."
    pacman -Sy --noconfirm archiso
fi

# Build directory
BUILD_DIR="/var/tmp/omarchy-iso-build"
OUTPUT_DIR="/home/hacker/omarchy-output"

log "Cleaning previous build..."
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR" "$OUTPUT_DIR"

log "Copying profile..."
cp -r /home/hacker/omarchy-iso/* "$BUILD_DIR/"

# Fix permissions
chmod +x "$BUILD_DIR/profiledef.sh"
chmod +x "$BUILD_DIR/airootfs/usr/local/bin/omarchy-live-setup"
chmod +x "$BUILD_DIR/airootfs/usr/local/bin/omarchy-first-run"

log "Building ISO (this takes 10-30 minutes)..."
mkarchiso -v -w "$BUILD_DIR/work" -o "$OUTPUT_DIR" "$BUILD_DIR"

log "Build complete!"
log "ISO location: $OUTPUT_DIR/"
ls -lh "$OUTPUT_DIR"/*.iso

# Generate checksums
cd "$OUTPUT_DIR"
for iso in *.iso; do
    sha256sum "$iso" > "$iso.sha256"
    log "SHA256: $(cat "$iso.sha256")"
done

echo ""
echo "══════════════════════════════════════════════════════════════"
echo "  OMARCHY ISO READY FOR VIRTUALBOX"
echo "══════════════════════════════════════════════════════════════"
echo ""
echo "To test in VirtualBox:"
echo "  1. Create new VM: Linux / Arch Linux (64-bit)"
echo "  2. RAM: 4096 MB (or more)"
echo "  3. Disk: 20 GB+ VDI"
echo "  4. Settings > Storage > Add ISO: $OUTPUT_DIR/omarchy-*.iso"
echo "  5. Settings > Network > Bridged Adapter (for WiFi testing)"
echo "  6. Settings > Display > Video Memory: 128 MB, Enable 3D Acceleration"
echo "  7. Start VM"
echo ""
echo "Live user: omarchy / omarchy"
echo "Root password: omarchy"
echo ""
echo "To write to USB:"
echo "  sudo dd if=$OUTPUT_DIR/omarchy-*.iso of=/dev/sdX bs=4M status=progress && sync"