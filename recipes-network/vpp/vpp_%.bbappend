# VPP's API generator (tools/vppapigen) needs the Python 'ply' module at
# configure time. The upstream vpp recipe omits it and lets cmake's
# find_package(Python3) pick the host python3 (which has no ply), so
# do_configure aborts with "No module named 'ply'". Force the native python3
# (which carries ply) and add the build-time deps. Recipe-level dependency
# selection only; no VPP source is patched.
inherit python3native
DEPENDS += "python3-native python3-ply-native"
EXTRA_OECMAKE:append = " -DPython3_EXECUTABLE=${PYTHON}"
