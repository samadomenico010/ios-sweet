#!/usr/bin/env bash
set -euo pipefail
cd ~/Projects/ios-sweet
OUT=payload

[ -f xnu/out/kernel.development.sweet ] || { echo "missing kernel: gh run download 46264045602 -n xnu-kernel -D xnu/out"; exit 1; }

# test init (static ad-hoc-signed Mach-O, served by mockfs as /sbin/launchd)
clang -target arm64-apple-ios16.0 -c tools/sweet-init.S -o $OUT/sweet-init.o
python3 tools/mkinit.py $OUT/sweet-init.o $OUT/sweet-init

# Apple device tree for QEMU (the "no /product node" warning is fine)
mkdir -p shim/out
python3 tools/mkadt.py shim/out/q.adt --qemu --highmem

# pack kernel + ADT + ramdisk + boot-args
python3 tools/mkpayload.py xnu/out/kernel.development.sweet shim/out/q.adt $OUT/payload.bin \
  --ramdisk $OUT/sweet-init \
  --cmdline 'debug=0xc serial=3 cpus=1 -enable_kprintf_spam -noprogress wdt=-1 wdt_test=no_user_checkin dtrace_kernel_symbol_mode=0 unentitled_ios_sim_launch=1 launchd_unsecure_cache=1 ignition_level=1 rd=virtblk0'

sha256sum $OUT/payload.bin | tee $OUT/payload.bin.sha256
ls -l $OUT
