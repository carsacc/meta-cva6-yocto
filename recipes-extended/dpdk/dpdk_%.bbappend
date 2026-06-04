COMPATIBLE_MACHINE:cv64a6-zcu111 = "cv64a6-zcu111"

# Keep the first compatibility pass small: build the core libraries, tools, and
# one simple example. This PoC has no NIC/PCIe path on the current ZCU111 setup.
EXTRA_OEMESON:cv64a6-zcu111 = " \
    -Denable_kmods=false \
    -Dexamples=helloworld \
    -Dtests=false \
"
