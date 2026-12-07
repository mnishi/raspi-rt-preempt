#!/bin/sh
set -eu

project_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
. "$project_dir/kernel-build-env.sh"

if [ -z "${KERNEL:-}" ]; then
    echo "KERNEL is unset; source the matching setenv-rpi*.sh first." >&2
    exit 2
fi

kernel_image=$KERNEL
case "$kernel_image" in
    *.img) ;;
    *) kernel_image=${kernel_image}.img ;;
esac

linux_dir=$project_dir/linux
release=$(make -s -C "$linux_dir" ARCH="$ARCH" CROSS_COMPILE="$CROSS_COMPILE" kernelrelease)
work_dir=$(mktemp -d "$project_dir/.rtkernel-package.XXXXXX")
archive_tmp=$project_dir/.rtkernel.tgz.$$
cleanup() {
    rm -rf -- "$work_dir"
    rm -f -- "$archive_tmp"
}
trap cleanup EXIT HUP INT TERM

payload=$work_dir/rtkernel
mkdir -p "$payload/boot" "$payload/lib/firmware/brcm"

install -m 0644 "$linux_dir/arch/arm/boot/zImage" "$payload/boot/$kernel_image"
find "$linux_dir/arch/arm/boot/dts" -maxdepth 1 -type f -name '*.dtb' \
    -exec cp -p -t "$payload/boot" {} +
cp -a "$linux_dir/arch/arm/boot/dts/overlays" "$payload/boot/"

make -C "$linux_dir" ARCH="$ARCH" CROSS_COMPILE="$CROSS_COMPILE" \
    INSTALL_MOD_PATH="$payload" DEPMOD="${DEPMOD:-depmod}" modules_install

# Kbuild records the host source path in these links; they are not useful on the Pi.
rm -f -- "$payload/lib/modules/$release/build" "$payload/lib/modules/$release/source"

firmware_source=$project_dir/firmware-nonfree/debian/added-firmware
if [ ! -d "$firmware_source" ]; then
    echo "Missing firmware source: $firmware_source" >&2
    exit 1
fi
cp -a "$firmware_source/." "$payload/lib/firmware/"

# The currently checked out firmware tree maps the Pi 3B board-specific
# filename to the newer BCM43436s image. This project targets the BCM43430A1
# on a Pi 3B, so use the matching firmware already present in the archive.
case "$KERNEL" in
    kernel7-rt|kernel7-rt.img)
        ln -sfn ../cypress/cyfmac43430-sdio.bin \
            "$payload/lib/firmware/brcm/brcmfmac43430-sdio.raspberrypi,3-model-b.bin"
        ln -sfn ../cypress/cyfmac43430-sdio.clm_blob \
            "$payload/lib/firmware/brcm/brcmfmac43430-sdio.raspberrypi,3-model-b.clm_blob"
        ;;
esac

for file in regulatory.db regulatory.db.p7s; do
    source_file=$project_dir/wireless-regdb/$file
    if [ ! -f "$source_file" ]; then
        echo "Missing wireless-regdb file: $source_file" >&2
        exit 1
    fi
    install -m 0644 "$source_file" "$payload/lib/firmware/$file"
done

bluetooth_firmware=$project_dir/bluez-firmware/debian/firmware/broadcom/BCM43430A1.hcd
if [ ! -f "$bluetooth_firmware" ]; then
    echo "Missing Bluetooth firmware: $bluetooth_firmware" >&2
    exit 1
fi
install -m 0644 "$bluetooth_firmware" "$payload/lib/firmware/brcm/BCM43430A1.hcd"

printf 'release=%s\nkernel_image=%s\n' "$release" "$kernel_image" > "$payload/BUILD-INFO"
find "$payload" -type d -exec chmod 0755 {} +
find "$payload" -type f -exec chmod 0644 {} +

tar -czf "$archive_tmp" -C "$work_dir" rtkernel -C "$project_dir" deploy.sh
mv -f -- "$archive_tmp" "$project_dir/rtkernel.tgz"
echo "Created $project_dir/rtkernel.tgz"
echo "Kernel release: $release"
echo "Boot image: /boot/$kernel_image"
