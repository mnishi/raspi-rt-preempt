#!/bin/sh
set -eu

project_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
. "$project_dir/kernel-build-env.sh"

if [ -z "${KERNEL:-}" ]; then
    echo "KERNEL is unset; source the matching setenv-rpi*.sh first." >&2
    exit 2
fi

make -C "$project_dir/linux" ARCH="$ARCH" CROSS_COMPILE="$CROSS_COMPILE" \
    -j"${JOBS:-4}" zImage modules dtbs

sh "$project_dir/archive.sh"
