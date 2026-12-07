raspi-rt-preempt
======

The scripted procedure for applying RT-Preempt patch to Raspberry Pi linux Kernal.  
See also https://www.raspberrypi.org/documentation/linux/kernel/building.md .

## Initial checkout

Clone the project, then initialize the submodules needed for the build. The
command names each required submodule explicitly so it does not fetch the
unused `tools` submodule. The parent repository records the firmware
submodule commits, so no separate checkout commands are needed.

```sh
git clone https://github.com/evdrvn/raspi-rt-preempt.git
cd raspi-rt-preempt
git submodule update --init --recursive \
    linux firmware-nonfree bluez-firmware wireless-regdb
```

### Remove the unused `tools` submodule from an existing checkout

The build uses the Ubuntu cross-compiler, so the bundled `tools` submodule is
not needed. From the project root, remove it with:

```sh
git rm -f -- tools
rm -rf .git/modules/tools
```

These commands discard local changes in `tools`, remove its working tree and
stage the `.gitmodules` and submodule-reference changes. Commit those changes
in the parent repository to make the removal permanent for other clones.

If `.git/modules/tools` was removed before `git rm` completed and Git reports
that `tools/../.git/modules/tools` is missing, remove the broken working tree
and index entry directly:

```sh
rm -rf -- tools
git update-index --force-remove -- tools
git config -f .gitmodules --remove-section submodule.tools
git add .gitmodules
```

## Build dependencies on Ubuntu

Install the packages on the Ubuntu build host before sourcing a `setenv-rpi*.sh` script:

```sh
sudo apt update
sudo apt install build-essential crossbuild-essential-armhf \
    bc bison flex libssl-dev libncurses-dev kmod
```

`crossbuild-essential-armhf` provides the 32-bit ARM toolchain with the
`arm-linux-gnueabihf-` prefix. `libncurses-dev` is needed for `make menuconfig`,
and `kmod` provides `depmod` for installing kernel modules.

* For 32-bit Raspberry Pi 0/1, Compute Module 
 
    The following procedure builds a patched kernel on x86-64 linux host.
    ```
    $ source ./setenv-rpi01-32.sh 
    $ sh ./patch.sh
    $ sh ./prepare-config.sh "$KCONFIG"
    $ sh ./build.sh
    ```

    If `linux/.config` is already set up, run `sh ./prepare-config.sh`
    without a template to keep its settings and use defaults for new options.

    `build.sh` builds the kernel and then creates `rtkernel.tgz` in the project
    directory. The archive includes the boot files, modules, firmware and
    `deploy.sh`.

    Copy `rtkernel.tgz` to the Raspberry Pi, then extract and install it:

    On the target,

    ```
    $ mkdir -p ~/rtkernel-deploy
    $ tar -xzf ~/rtkernel.tgz -C ~/rtkernel-deploy
    $ cd ~/rtkernel-deploy
    $ sudo sh ./deploy.sh
    $ sudo reboot
    ```

    `deploy.sh` requires `/boot` to be mounted. It installs the packaged
    kernel image, device tree files, modules and firmware without deleting
    existing boot or firmware files. It backs up `/boot/config.txt` once to
    `/boot/config.txt.pre-rt-preempt`, then selects the packaged image in a
    managed `[all]` section at the end of `config.txt`. The Pi 2/3 profile
    names its image `kernel7-rt.img`.

* For 32-bit Raspberry Pi 2/3/3+, Compute Module 3

    Change Only the following part of the procedure of Raspberry Pi 0/1
    ```
    $ source ./setenv-rpi23-32.sh 

    ```
    
    And, avoiding freezes/crashes, add the folloing to `/boot/cmdline.txt`. (See also https://www.osadl.org/Single-View.111+M5c03315dc57.0.html) 
    ```
    dwc_otg.fiq_enable=0 dwc_otg.fiq_fsm_enable=0
    ```

* For 32-bit Raspberry Pi 4 

    Change Only the following part of the procedure of Raspberry Pi 2/3/3+
    ```
    $ source ./setenv-rpi4-32.sh 

    ```
