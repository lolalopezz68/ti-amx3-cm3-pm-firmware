include ../makedefs

OBJS =  init.o

EXE = nonsec

.PHONY: all clean

all: $(EXE).bin $(EXE)_pad.bin

$(EXE)_pad.bin:
	objcopy -I binary -O binary --gap-fill 0x00 --pad-to $(NONSEC_IMAGE_SIZE) $(EXE).bin $(EXE)_pad.bin

$(EXE).bin: $(EXE).out
	$(BIN) $(BINFLAGS) $< $(EXE).bin

$(EXE).out: $(OBJS)
	$(LD) $(LDFLAGS) -o $@ $^ -lgcc

clean:
	rm -rf $(OBJS) *.bin $(EXE).out $(EXE).map $(EXE)_pad.bin
