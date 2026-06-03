# ZCU111 DPDK/VPP Compatibility PoC

## Scope

This branch studies whether the Vantelis dataplane packages can be built for
the CVA6 ZCU111 Yocto platform as a software compatibility proof of concept.

The current hardware platform has no Ethernet/NIC path attached to CVA6, so
the goal is compile-time and minimal userspace compatibility only. Packet I/O,
forwarding performance, kernel drivers, and NIC dataplane validation are out of
scope.

## Baseline

- Yocto series: honister
- Machine: `cv64a6-zcu111`
- Known-good milestone: `zcu111-yocto-userspace`
- Tested DPDK layer: `meta-dpdk` honister
- Tested DPDK recipe: `dpdk_20.11.1`

## DPDK Result

DPDK was made visible to BitBake for the ZCU111 machine with a machine-specific
`.bbappend`:

```text
recipes-extended/dpdk/dpdk_20.11.1.bbappend
```

This is intentionally limited to recipe-level enablement:

- enable `dpdk_20.11.1` only for `cv64a6-zcu111`
- disable kernel modules
- disable tests
- build only the simple `helloworld` example

The compile-only test command was:

```sh
MACHINE=cv64a6-zcu111 bitbake dpdk
```

BitBake selected DPDK 20.11.1 correctly, fetched dependencies, and reached the
DPDK Meson configure step. The configure step failed with:

```text
../git/meson.build:37:0: ERROR: Unknown variable "arch_subdir".
```

Root cause:

DPDK 20.11.1 Meson only maps these architecture families:

```text
x86      -> config/x86
arm/aarch -> config/arm
ppc      -> config/ppc
```

There is no RISC-V path:

```text
config/riscv        missing
lib/librte_eal/riscv/include  missing
```

The Yocto compiler triplet and Meson host detection are correct:

```text
Host machine cpu family: riscv64
Host machine cpu: riscv64
```

Therefore the failure is not a ZCU111 machine configuration issue. The DPDK
version available in the honister `meta-dpdk` layer does not support RISC-V at
the DPDK architecture layer.

Conclusion:

DPDK is **not compatible easily** with this honister/RISC-V platform. Making it
build would require porting or backporting RISC-V architecture support into
DPDK itself, which is outside the scope of this feasibility PoC.

## VPP Result

No VPP recipe exists in the current honister layer stack.

The available `meta-vpp` layer found in the OpenEmbedded Layer Index targets
scarthgap and provides VPP v25.06 recipes. That layer depends on DPDK.

Given that:

- the current platform is honister,
- the available VPP layer is for a much newer Yocto series,
- VPP depends on DPDK,
- and DPDK 20.11.1 from honister lacks RISC-V architecture support,

VPP is also **not compatible easily** in this platform stack without a larger
Yocto upgrade and/or package porting effort.

## Study Conclusion

For the current CVA6 ZCU111 Yocto/honister stack:

- DPDK can be added at layer/recipe level, but does not configure for RISC-V.
- VPP has no matching honister recipe and depends on DPDK.
- Both packages are unsuitable for a quick compile-and-run PoC on this platform.

This is a useful feasibility result: the limitation is the software package
ecosystem for RISC-V in the selected Yocto/DPDK/VPP versions, not the CVA6
Linux userspace bring-up.

## References

- OpenEmbedded Layer Index, `meta-dpdk` layer:
  https://layers.openembedded.org/layerindex/branch/master/layer/meta-dpdk/
- OpenEmbedded Layer Index, honister `dpdk` recipe:
  https://layers.openembedded.org/layerindex/recipe/80401/
- OpenEmbedded Layer Index, `meta-vpp` layer:
  https://layers.openembedded.org/layerindex/branch/scarthgap/layer/meta-vpp/
- FD.io VPP project overview:
  https://fd.io/technology
