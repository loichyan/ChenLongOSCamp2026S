#!/usr/bin/env bash
set -e
BUSY_BOX_DIR=${BUSY_BOX_DIR:-'tmp/rootfs'}

mkdir -p ./tmp/mnt_rootfs
fallocate -l 64M ext4_100m.img
mkfs.ext4 -O ^metadata_csum,^64bit,^huge_file,^dir_nlink,^flex_bg -F ext4_100m.img
sudo mount -o loop ext4_100m.img tmp/mnt_rootfs
sudo cp -a ${BUSY_BOX_DIR}/* tmp/mnt_rootfs/
sudo cp ../src/init.sh tmp/mnt_rootfs/init.sh
sudo chmod +x tmp/mnt_rootfs/init.sh
sync
sudo umount tmp/mnt_rootfs
