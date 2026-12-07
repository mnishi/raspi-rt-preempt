#!/bin/sh
set -eu

if [ "$(id -u)" -ne 0 ]; then
    echo "Run this script as root: sudo sh deploy.sh" >&2
    exit 1
fi

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
payload=$script_dir/rtkernel
modules_dir=$payload/lib/modules

if [ ! -d "$payload/boot" ] || [ ! -d "$modules_dir" ] || [ ! -d "$payload/lib/firmware" ]; then
    echo "Package payload is missing. Extract rtkernel.tgz first, then run deploy.sh." >&2
    exit 1
fi

if ! mountpoint -q /boot; then
    echo "/boot is not a mount point; refusing to install into the root filesystem." >&2
    exit 1
fi

release=
for module_dir in "$modules_dir"/*; do
    [ -d "$module_dir" ] || continue
    if [ -n "$release" ]; then
        echo "Package contains more than one kernel module release." >&2
        exit 1
    fi
    release=${module_dir##*/}
done
if [ -z "$release" ]; then
    echo "Package contains no kernel modules." >&2
    exit 1
fi

kernel_image=$(sed -n 's/^kernel_image=//p' "$payload/BUILD-INFO" 2>/dev/null | head -n 1)
case "$kernel_image" in
    ''|*/*)
        echo "Invalid kernel_image in BUILD-INFO." >&2
        exit 1
        ;;
esac
if [ ! -f "$payload/boot/$kernel_image" ]; then
    echo "Kernel image listed in BUILD-INFO is missing." >&2
    exit 1
fi
if [ ! -f /boot/config.txt ]; then
    echo "/boot/config.txt is missing; refusing to change boot selection." >&2
    exit 1
fi

echo "Installing kernel release $release"
cp -a "$payload/boot/." /boot/
cp -a "$payload/lib/." /lib/
depmod -a "$release"
sync

config_backup=/boot/config.txt.pre-rt-preempt
if [ ! -e "$config_backup" ]; then
    cp /boot/config.txt "$config_backup"
fi
config_tmp=$(mktemp /boot/.config.txt.XXXXXX)
trap 'rm -f -- "$config_tmp"' EXIT HUP INT TERM
awk '
    $0 == "# BEGIN raspi-rt-preempt kernel selection" { skip = 1; next }
    $0 == "# END raspi-rt-preempt kernel selection" { skip = 0; next }
    !skip { print }
' /boot/config.txt > "$config_tmp"
cat >> "$config_tmp" <<EOF

# BEGIN raspi-rt-preempt kernel selection
[all]
kernel=$kernel_image
# END raspi-rt-preempt kernel selection
EOF
chmod 0644 "$config_tmp"
mv -f -- "$config_tmp" /boot/config.txt
trap - EXIT HUP INT TERM
sync
echo "Installed /boot/$kernel_image and selected it in /boot/config.txt."
echo "Deployment completed. Reboot the Raspberry Pi to use the installed kernel."
