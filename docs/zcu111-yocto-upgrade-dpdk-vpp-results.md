# ZCU111 CVA6 — DPDK/VPP on a scarthgap Yocto stack: results

**Goal.** Determine whether DPDK and VPP can be built for the CVA6 ZCU111
RISC-V (`cv64a6-zcu111`, riscv64/rv64gc) target on a newer (scarthgap) Yocto
layer stack, using **recipe/layer integration only** — no patching of DPDK or
VPP source. If a build requires package source porting, stop and record it.

**Bottom line.**
- **DPDK 23.11.5 — COMPATIBLE.** Builds and packages for riscv64 with three
  small, recipe-level integration fixes (no DPDK source patched).
- **VPP v25.06-rc0 — NOT COMPATIBLE without source porting.** It configures,
  finds and links the RISC-V DPDK, and starts compiling, then fails because
  VPP's vector library (`vppinfra`) lacks RISC-V implementations of its SIMD
  intrinsics. Fixing this means porting VPP source → out of scope → stopped.

This is a **build/package feasibility** result on the build host. It is not an
on-target run, has no NIC/PCIe datapath, and says nothing about performance
(the CVA6 prototype is single-core at 50 MHz).

## Layer stack (pinned)
Workspace: `riscv-cores/cva6-yocto-scarthgap` (separate from the honister
`cva6-yocto`). Manifest: `tools/manifests/cva6-yocto-scarthgap-dpdk-vpp.xml`.

| Layer | Revision |
|---|---|
| openembedded-core (scarthgap) | `ece80784b4` |
| bitbake | branch `2.8` (`82abbfcd`) |
| meta-openembedded (scarthgap) | `d8cc4e4400` |
| meta-riscv (scarthgap) | `76727db9` |
| meta-dpdk (scarthgap) | `3984c389` |
| meta-vpp | `ec482adb` |
| meta-cva6-yocto | branch `zcu111-yocto-upgrade-dpdk-vpp-poc` |

Available recipes (parse): `dpdk` 23.11.5 / 22.11.11; `vpp` v25.06-rc0.
The honister stack offered only DPDK 20.11.1 (no RISC-V) and no VPP — see
`zcu111-dpdk-vpp-compatibility.md`.

## DPDK 23.11.5 — COMPATIBLE (recipe-level)
DPDK has had RISC-V support since ~22.07. On scarthgap it builds for our
machine after recipe-level integration only:

1. `conf/layer.conf`: `LAYERSERIES_COMPAT_meta-openhw = "honister scarthgap"`.
2. `recipes-extended/dpdk/dpdk_%.bbappend` (was `dpdk_20.11.1.bbappend`):
   `COMPATIBLE_MACHINE:cv64a6-zcu111` to enable the recipe (meta-dpdk defaults
   `COMPATIBLE_MACHINE="null"`), minimal build (`-Denable_kmods=false
   -Dexamples=helloworld -Dtests=false`), and — the key fix — inject the
   generic RISC-V `vendor_id`/`arch_id` into the meson cross-file via
   `do_write_config`. DPDK's `config/riscv/meson.build` reads these from the
   cross-file on cross builds *by design* (it cannot probe them in userspace);
   OE's generated `meson.cross` omits them, which otherwise aborts configure
   with `Unknown property for host machine: vendor_id`.
3. `setup-scarthgap-dpdk-vpp.sh`: `PREFERRED_VERSION_dpdk = "23.11.5"`.

**No DPDK source was patched.** Evidence of a real riscv64 build:
- `dpdk-helloworld`: `ELF 64-bit LSB executable, UCB RISC-V, RVC, double-float ABI`.
- `librte_*.so.24` libraries; `rte_build_config.h`: `RTE_ARCH = riscv`, `RTE_ARCH_RISCV`.
- ipks: `dpdk`, `dpdk-dev`, `dpdk-examples`, `dpdk-tools` (`_riscv64.ipk`).

Failure class: **metadata/recipe-level only — resolved.**

## VPP v25.06-rc0 — NOT COMPATIBLE (source porting required)
Progress with recipe-level integration only:
- `recipes-network/vpp/vpp_%.bbappend`: `inherit python3native` +
  `DEPENDS += "python3-native python3-ply-native"` +
  `-DPython3_EXECUTABLE=${PYTHON}`. The upstream `vpp_git.bb` omits the Python
  `ply` build dep (needed by `tools/vppapigen`) and lets cmake pick the host
  python3 (no ply), aborting configure with `No module named 'ply'`.
- After that, **configure succeeds**, finds and links our RISC-V DPDK
  (`Found libdpdk, version 23.11.5`), and `do_compile` starts (≈745/2207 tasks).

It then fails to compile VPP source:
```
src/vnet/ethernet/interface.c:554:18: error: incompatible types when assigning
  to type 'u32x4' {aka '__vector(4) unsigned int'} from type 'int'
  warning: implicit declaration of function 'u32x4_gather'
  (also: 'u32x4_is_all_equal', interface.c:558)
```
VPP's `vppinfra` SIMD/vector helpers (`u32x4_gather`, `u32x4_is_all_equal`,
…) are implemented for x86 (SSE/AVX) and ARM (NEON) but **not for RISC-V**.
The implicit-declaration → `int`-to-vector assignment is a hard compile error.

Resolving this requires adding RISC-V implementations (RVV or scalar
fallbacks) to VPP's vector library — i.e. **porting VPP source**, which is out
of scope. **Stopped here per the study rules.**

Failure class: **source-porting-level — stop.**

## Conclusion for the VANTELIS dataplane question
- The RISC-V Linux userland (Yocto) and **DPDK** are available today on a
  modern (scarthgap) stack with only trivial recipe integration — no porting.
- **VPP is not yet portable to RISC-V without upstream/source work**: its core
  vector library has no RISC-V backend as of v25.06-rc0.
- Even when both build, this is a functional/packaging result only. The
  appliance throughput target is a separate matter and is not addressable on a
  single-core 50 MHz CVA6 prototype; it needs multicore + accelerators + a much
  higher clock / ASIC.

## Reproduce
```sh
cd riscv-cores/cva6-yocto-scarthgap
. ./openembedded-core/oe-init-build-env build
MACHINE=cv64a6-zcu111 bitbake dpdk     # succeeds (riscv64)
MACHINE=cv64a6-zcu111 bitbake vpp      # fails in do_compile (vppinfra SIMD)
```
Kernel/OpenSBI machine integration is intentionally not built on this branch
(the honister 5.10 linux-yocto append is BBMASKed); a bootable scarthgap image
is a separate platform-upgrade task.
