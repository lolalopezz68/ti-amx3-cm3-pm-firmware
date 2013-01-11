include ../makedefs

OBJS = skern.o skernel.o debug.o

EXE = s-kernel

.PHONY: all clean

all: $(EXE).bin $(EXE)_pad.bin

$(EXE)_pad.bin:
	objcopy -I binary -O binary --gap-fill 0x00 --pad-to $(SEC_IMAGE_SIZE) $(EXE).bin $(EXE)_pad.bin

$(EXE).bin: $(EXE).out
	$(BIN) $(BINFLAGS) $< $@

$(EXE).out: $(OBJS)
	$(LD) $(LDFLAGS) -o $@ $^

clean:
	rm -rf $(OBJS) $(EXE).bin $(EXE).out $(EXE).map *.bin
