#!/bin/sh
#wget https://www.kernel.org/pub/linux/kernel/projects/rt/5.15/older/patch-5.15.92-rt57.patch.gz
cp patch-5.15.92-rt57.patch.gz ./linux
cd linux
zcat patch-5.15.92-rt57.patch.gz | patch -p1
