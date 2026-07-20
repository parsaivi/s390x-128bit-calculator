# 128-bit Calculator (s390x / IBM z/Architecture Assembly)

A signed 128-bit integer calculator (`+`, `-`, `*`, `/`) written directly in
IBM z/Architecture (s390x) assembly. z/Architecture general-purpose
registers are 64 bits wide, so representing, printing, and computing on
values twice that width means implementing multi-word arithmetic —
carry/borrow propagation, 128-bit long division, decimal string
conversion — entirely by hand, one instruction at a time. See
[`docs/ALGORITHM.md`](docs/ALGORITHM.md) for a full breakdown of how each
operator is built out of 64-bit primitives.

Originally built for the *Computer Structure and Language* course at
Sharif University of Technology; see [Credits](#credits).

## Features

- Signed 128-bit add, subtract, multiply, and divide (with remainder)
- Arbitrary-precision decimal parsing and printing (no libc bignum support
  — the digit-by-digit conversion is implemented from scratch)
- Interactive REPL: keep entering `number operator number` triples until
  you type `exit`

## Requirements

s390x is a mainframe architecture, so running this needs a cross
toolchain and an emulator:

- `binutils-s390x-linux-gnu` (the `s390x-linux-gnu-as` assembler)
- `gcc-s390x-linux-gnu` (the `s390x-linux-gnu-gcc` cross-linker, to link
  against glibc for `printf`/`scanf`)
- `qemu-user` (specifically `qemu-s390x`, to run the resulting binary on
  a non-s390x host)

On Debian/Ubuntu:

```sh
sudo apt-get install gcc-s390x-linux-gnu binutils-s390x-linux-gnu qemu-user
```

## Build & Run

```sh
make        # assemble + link -> build/calc128
make run    # build (if needed) and run under qemu-s390x
make test   # build (if needed) and run the test suite
make clean
```

## Usage

```
$ make run
--- 128-bit Calculator ---
-9
+
3
Low  Bits: 9 - High Bits: 0
Low  Bits: 3 - High Bits: 0
= -6
--------------------------
6
/
2
Low  Bits: 6 - High Bits: 0
Low  Bits: 2 - High Bits: 0
remainder = 0
= 3
--------------------------
2
-
5
Low  Bits: 2 - High Bits: 0
Low  Bits: 5 - High Bits: 0
= -3
--------------------------
exit
```

Supported operators: `+`, `-`, `*`, `/` (division also prints the
remainder). Numbers are signed and may be up to 128 bits (39 decimal
digits); results that overflow 128 bits are truncated to their low 128
bits rather than reported as an error.

## Testing

`tests/` contains a golden-output test suite: input transcripts paired
with expected output, covering every sign combination for each operator
plus a value spanning the high 64-bit word. Run with `make test`.

## Repository layout

```
src/calc128.s   the assembly source
Makefile        build / run / test targets
tests/          input/output fixtures + test runner
docs/           algorithm notes; original project report (Farsi)
```

## Credits

Written by Mehdi Ostadmohammadi, Sarina Farzadnasab, Mahdyar Mostashar, and
Parsa Malekian, for the Computer Structure and Language course at Sharif
University of Technology, under Dr. Asadi. See
[`docs/project_report_fa.pdf`](docs/project_report_fa.pdf) for the original
project report (Farsi).

## License

MIT — see [LICENSE](LICENSE).
