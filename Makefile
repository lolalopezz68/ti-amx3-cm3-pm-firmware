# /*
#  * Copyright (C) 2013 Texas Instruments Incorporated - http://www.ti.com/
#  *
#  *  Redistribution and use in source and binary forms, with or without
#  *  modification, are permitted provided that the following conditions
#  *  are met:
#  *
#  *    Redistributions of source code must retain the above copyright
#  *    notice, this list of conditions and the following disclaimer.
#  *
#  *    Redistributions in binary form must reproduce the above copyright
#  *    notice, this list of conditions and the following disclaimer in the
#  *    documentation and/or other materials provided with the
#  *    distribution.
#  *
#  *    Neither the name of Texas Instruments Incorporated nor the names of
#  *    its contributors may be used to endorse or promote products derived
#  *    from this software without specific prior written permission.
#  *
#  *  THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS
#  *  "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT
#  *  LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR
#  *  A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT
#  *  OWNER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL,
#  *  SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT
#  *  LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE,
#  *  DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY
#  *  THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
#  *  (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
#  *  OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
#  *
#  */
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
	@echo "#define ARM_ERRATA_763126 1" >>config.h
	@echo "#define ARM_ERRATA_798870 1" >>config.h
	@echo "#define ARM_ERRATA_799270 1" >>config.h

	(cd sec; make)
	(cd non-sec; make)
	cat $(NONSECPADBIN) >> $(IMAGE).bin
	cat $(SECPADBIN) >> $(IMAGE).bin

clean:
	rm -rf *.bin
	rm -f config.h
	cd non-sec; make clean;
	cd sec; make clean;
