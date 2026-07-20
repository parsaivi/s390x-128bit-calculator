AS      := s390x-linux-gnu-as
CC      := s390x-linux-gnu-gcc
EMU     := qemu-s390x

CFLAGS  := -z noexecstack -m64 -pipe -static -no-pie -std=c17

SRC     := src/calc128.s
BUILD   := build
OBJ     := $(BUILD)/calc128.o
BIN     := $(BUILD)/calc128

.PHONY: all build run test clean check-toolchain

all: build

check-toolchain:
	@command -v $(AS) >/dev/null 2>&1 || { echo "Missing $(AS). Install with: sudo apt-get install gcc-s390x-linux-gnu binutils-s390x-linux-gnu"; exit 1; }
	@command -v $(CC) >/dev/null 2>&1 || { echo "Missing $(CC). Install with: sudo apt-get install gcc-s390x-linux-gnu"; exit 1; }
	@command -v $(EMU) >/dev/null 2>&1 || { echo "Missing $(EMU). Install with: sudo apt-get install qemu-user"; exit 1; }

build: check-toolchain $(BIN)

$(OBJ): $(SRC)
	@mkdir -p $(BUILD)
	$(AS) -o $@ $<

$(BIN): $(OBJ)
	$(CC) $(CFLAGS) -o $@ $< -lm

run: build
	$(EMU) ./$(BIN)

test: build
	@bash tests/run_tests.sh $(BIN) $(EMU)

clean:
	rm -rf $(BUILD)
