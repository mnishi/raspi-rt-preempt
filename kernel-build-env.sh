#!/bin/sh

ARCH=${ARCH:-arm}
if [ "${CROSS_COMPILE+x}" != x ]; then
    case "$(uname -m)" in
        arm|armv[5-8]*) CROSS_COMPILE= ;;
        *) CROSS_COMPILE=arm-linux-gnueabihf- ;;
    esac
fi
export ARCH CROSS_COMPILE
