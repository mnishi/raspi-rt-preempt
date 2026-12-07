#!/bin/sh
set -eu

if [ "$#" -gt 1 ]; then
    printf 'Usage: %s [config-template]\n' "$0" >&2
    exit 2
fi

project_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
. "$project_dir/kernel-build-env.sh"

kernel_dir=$project_dir/linux
config=${1-"$kernel_dir/.config"}
if [ ! -f "$config" ] || [ ! -r "$config" ]; then
    printf 'Cannot read configuration: %s\n' "$config" >&2
    exit 1
fi

staging_dir=$(mktemp -d "$kernel_dir/.config-prepare.XXXXXX")
trap 'rm -rf -- "$staging_dir"' EXIT
cp -- "$config" "$staging_dir/.config"

make -C "$kernel_dir" ARCH="$ARCH" CROSS_COMPILE="$CROSS_COMPILE" \
    KCONFIG_CONFIG="$staging_dir/.config" olddefconfig
if ! cmp -s -- "$staging_dir/.config" "$kernel_dir/.config"; then
    mv -f -- "$staging_dir/.config" "$kernel_dir/.config"
fi
