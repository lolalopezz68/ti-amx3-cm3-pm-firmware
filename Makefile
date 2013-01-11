include makedefs

NONSECPADBIN = non-sec/nonsec_pad.bin
SECPADBIN = sec/s-kernel_pad.bin
IMAGE = skern

BOOTROM_VERSION = 1

.PHONY: all clean

all:
	@if [ -f skern.bin ] ; \
	then \
		make clean; \
	fi
	@echo "#define IMAGE_LOAD_ADDR ${IMAGE_LOAD_ADDR}" >>config.h
	@echo "#define RBL_MON_STACK_START ${RBL_MON_STACK_START}" >>config.h
	@echo "#define RBL_MON_STACK_SIZE ${RBL_MON_STACK_SIZE}" >>config.h
	@echo "#define NONSEC_IMAGE_SIZE ${NONSEC_IMAGE_SIZE}" >>config.h
	@echo "#define ARM_MAGIC_ADDR_START ${ARM_MAGIC_ADDR_START}" >>config.h

	(cd sec; make)
	(cd non-sec; make)
	cat $(NONSECPADBIN) >> $(IMAGE).bin
	cat $(SECPADBIN) >> $(IMAGE).bin

clean:
	rm -rf *.bin
	rm -f config.h
	cd non-sec; make clean;
	cd sec; make clean;
