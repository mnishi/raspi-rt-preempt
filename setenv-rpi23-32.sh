#!/bin/bash
export CURRENT=$(cd $(dirname $BASH_SOURCE); pwd)
export ARCH=arm
export CROSS_COMPILE=arm-linux-gnueabihf-
export INSTALL_MOD_PATH=$CURRENT/rtkernel
export KERNEL=kernel7-rt
export KCONFIG=config.rpi23-32

