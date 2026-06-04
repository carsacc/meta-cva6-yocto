COMPATIBLE_MACHINE:cv64a6-zcu111 = "cv64a6-zcu111"

# Keep the first compatibility pass small: build the core libraries, tools, and
# one simple example. This PoC has no NIC/PCIe path on the current ZCU111 setup.
EXTRA_OEMESON:cv64a6-zcu111 = " \
    -Denable_kmods=false \
    -Dexamples=helloworld \
    -Dtests=false \
"

# DPDK's config/riscv/meson.build reads vendor_id/arch_id from the meson
# cross-file on cross builds (by design - it cannot probe them in userspace).
# OE's generated meson.cross omits them, so do_configure aborts with
# "Unknown property for host machine: vendor_id". Inject a generic RISC-V
# vendor/arch into the cross-file's [properties] section. This is recipe-level
# integration (configuring DPDK's existing generic RISC-V target); no DPDK
# source is patched.
do_write_config:append:cv64a6-zcu111() {
    sed -i "/^\[properties\]/a vendor_id = 'generic'\narch_id = 'generic'" ${WORKDIR}/meson.cross
}
