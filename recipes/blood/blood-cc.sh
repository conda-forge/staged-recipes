#!/bin/sh
# Clang for Blood inside a conda environment. Blood passes an explicit --target, which stops
# conda's per-triple clang config (and its --sysroot) from applying; without the sysroot,
# lld cannot resolve the /lib64 paths in the sysroot's libc linker scripts. -fuse-ld=lld keeps
# clang off conda's GNU ld, which rejects Blood's thread-local runtime symbols.
prefix=$(CDPATH='' cd -- "$(dirname -- "$0")/../.." && pwd)
for sysroot in "$prefix"/*-conda-linux-gnu/sysroot; do
    if [ -d "$sysroot" ]; then exec "$prefix/bin/clang" -fuse-ld=lld --sysroot="$sysroot" "$@"; fi
done
exec "$prefix/bin/clang" -fuse-ld=lld "$@"
