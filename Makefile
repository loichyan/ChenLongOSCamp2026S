# Build Options
export ARCH := riscv64
export LOG := warn
export DWARF := n
export MEMTRACK := n

# QEMU Options
export BLK := y
export NET := y
export VSOCK := n
export MEM := 1G
export ICOUNT := n

# Generated Options
export A := $(PWD)
export NO_AXSTD := y
export AX_LIB := axfeat
export APP_FEATURES := qemu

ifeq ($(MEMTRACK), y)
	APP_FEATURES += starry-api/memtrack
endif

default: build

ROOTFS_URL = https://github.com/Starry-OS/rootfs/releases/download/20250917
ROOTFS_IMG = rootfs-$(ARCH).img

rootfs:
	@if [ ! -f $(ROOTFS_IMG) ]; then \
		echo "Image not found, downloading..."; \
		curl -f -L $(ROOTFS_URL)/$(ROOTFS_IMG).xz -O; \
		xz -d $(ROOTFS_IMG).xz; \
	fi
	@cp $(ROOTFS_IMG) arceos/disk.img

img:
	@echo -e "\033[33mWARN: The 'img' target is deprecated. Please use 'rootfs' instead.\033[0m"
	@$(MAKE) --no-print-directory rootfs

defconfig justrun clean:
	@make -C arceos $@

build run debug disasm: defconfig
	@make -C arceos $@

# Aliases
rv:
	$(MAKE) ARCH=riscv64 run

la:
	$(MAKE) ARCH=loongarch64 run

vf2:
	$(MAKE) ARCH=riscv64 APP_FEATURES=vf2 MYPLAT=axplat-riscv64-visionfive2 BUS=mmio build

sg2002: sg2002-patch sg2002-build sg2002-unpatch

sg2002-build:
	$(MAKE) ARCH=riscv64 APP_FEATURES=sg2002 MYPLAT=axplat-riscv64-sg2002 BUS=mmio build
	riscv64-linux-musl-objdump -x -a -D ./StarryOS_sg2002.elf > asm.txt

sg2002-patch:
	git -C crates/axcpu apply $(PWD)/crates/axcpu.patch
	git -C crates/page_table_multiarch apply $(PWD)/crates/page_table_multiarch.patch
	git -C crates/riscv apply $(PWD)/crates/riscv.patch

sg2002-unpatch:
	git -C crates/axcpu reset --hard HEAD
	git -C crates/page_table_multiarch reset --hard HEAD
	git -C crates/riscv reset --hard HEAD

sg2002-rootfs: busybox
	cd rootfs && ./rootfs.sh

busybox:
	$(MAKE) -C rootfs/busybox ARCH=riscv CROSS_COMPILE=riscv64-linux-musl- CONFIG_PREFIX=$(PWD)/rootfs/tmp/rootfs defconfig
	sed -i \
		-e 's/^CONFIG_SHA1_HWACCEL=y/CONFIG_SHA1_HWACCEL=n/' \
		-e 's/^CONFIG_SHA256_HWACCEL=y/CONFIG_SHA256_HWACCEL=n/' \
		-e 's/# CONFIG_STATIC is not set/CONFIG_STATIC=y/' \
		rootfs/busybox/.config
	$(MAKE) -C rootfs/busybox ARCH=riscv CROSS_COMPILE=riscv64-linux-musl- CONFIG_PREFIX=$(PWD)/rootfs/tmp/rootfs install


.PHONY: build run justrun debug disasm clean busybox
