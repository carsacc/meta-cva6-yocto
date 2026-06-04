#!/usr/bin/env bash
# NOTE: no `-u`: sourcing oe-init-build-env references unset vars (BBSERVER...).
set -eo pipefail

DIR="${DIR:-build}"
MACHINE="${MACHINE:-cv64a6-zcu111}"
CONFFILE="conf/auto.conf"

echo "Init OpenEmbedded build directory: ${DIR}"
. ./openembedded-core/oe-init-build-env "${DIR}"

echo "Adding scarthgap layers"
bitbake-layers add-layer ../meta-openembedded/meta-oe
bitbake-layers add-layer ../meta-openembedded/meta-python
bitbake-layers add-layer ../meta-openembedded/meta-networking
bitbake-layers add-layer ../meta-riscv
bitbake-layers add-layer ../meta-dpdk
bitbake-layers add-layer ../meta-vpp
bitbake-layers add-layer ../meta-cva6-yocto

echo "Creating ${CONFFILE}"
cat > "${CONFFILE}" <<EOF_CONF
MACHINE ?= "${MACHINE}"

EXTRA_IMAGE_FEATURES:append = " debug-tweaks tools-debug package-management"
DISTRO_FEATURES:append = " largefile multiarch pam"
INIT_MANAGER = "mdev-busybox"
HOSTTOOLS_NONFATAL:append = " ssh"

# This branch studies package compatibility first. The existing linux-yocto
# append targets the original honister/OpenHW 5.10 kernel and becomes a
# dangling append on scarthgap, so mask it for the DPDK/VPP package build pass.
BBMASK:append = "|.*/meta-cva6-yocto/recipes-kernel/linux/linux-yocto_5.10.bbappend"

# scarthgap meta-dpdk provides 23.11.5 and 22.11.11 (RISC-V supported since
# DPDK 22.07); honister's 20.11.1 is not present here. Pin the newest available.
PREFERRED_VERSION_dpdk = "23.11.5"

# Keep the first pass narrow. Add image packages only after dpdk/vpp parse and
# compile as standalone recipes.
PACKAGECONFIG:append:pn-qemu-native = " sdl"
PACKAGECONFIG:append:pn-nativesdk-qemu = " sdl"
USER_CLASSES ?= "buildstats buildhistory buildstats-summary"
EOF_CONF

echo ""
echo "Next commands:"
echo "  MACHINE=${MACHINE} bitbake-layers show-recipes dpdk vpp"
echo "  MACHINE=${MACHINE} bitbake dpdk"
echo "  MACHINE=${MACHINE} bitbake vpp"
