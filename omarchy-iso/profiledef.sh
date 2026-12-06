#!/bin/bash
# Omarchy ISO Profile Definition
# Builds a beautiful, modern Arch-based ISO with Omarchy desktop

iso_name="omarchy"
iso_label="OMARCHY_$(date +%Y%m)"
iso_publisher="Omarchy Linux <https://omarchy.org>"
iso_application="Omarchy Linux Live/Install ISO"
iso_version="$(date +%Y.%m.%d)"
install_dir="arch"
buildmodes=('iso')
bootmodes=('bios.syslinux.mbr' 'bios.syslinux.eltorito' 'uefi-x64.systemd-boot.esp' 'uefi-x64.systemd-boot.eltorito')
arch="x86_64"
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' '15' '-b' '1M')
file_permissions=(
    ["/etc/shadow"]="0:0:400"
    ["/etc/gshadow"]="0:0:400"
    ["/etc/sudoers"]="0:0:440"
    ["/root/.ssh"]="0:0:700"
    ["/root/.ssh/authorized_keys"]="0:0:600"
    ["/etc/polkit-1/rules.d"]="0:0:750"
    ["/usr/local/bin/omarchy-first-run"]="0:0:755"
)