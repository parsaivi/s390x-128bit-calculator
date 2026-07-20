# 128-bit Calculator (s390x / IBM z/Architecture Assembly)

A signed 128-bit integer calculator (`+`, `-`, `*`, `/`) written in
z/Architecture (s390x) assembly. IBM's s390x GPRs are 64 bits wide, so
values twice that width, and every arithmetic operation on them, have to
be built in software out of 64-bit primitives — see
[`docs/ALGORITHM.md`](docs/ALGORITHM.md) for how each operator does that.

Originally a project for the *Computer Structure and Language* course at
Sharif University of Technology (Fall 1403 / 2025); see
[Credits](#credits). This repository is a standalone extraction of just
that project (the course also included an unrelated computer-vision
assignment, kept out of this repo).

## Requirements

Because s390x is a mainframe architecture, you almost certainly aren't
running it natively — building and running this requires a cross
toolchain and an emulator:

- `binutils-s390x-linux-gnu` (the `s390x-linux-gnu-as` assembler)
- `gcc-s390x-linux-gnu` (the `s390x-linux-gnu-gcc` cross-linker, so the
  assembled object can link against glibc for `printf`/`scanf`)
- `qemu-user` (specifically `qemu-s390x`, to execute the resulting s390x
  binary on a non-s390x host)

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

The calculator reads triples of lines — `number`, `operator`, `number` —
repeated for as many operations as you want, terminated by `exit`:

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

(the `Low Bits: ... - High Bits: ...` lines are debug echo output that was
left in the original submission — see Known limitations.)

Supported operators: `+`, `-`, `*`, `/` (division also prints the
remainder). Numbers are signed and may be up to 128 bits (39 decimal
digits); values that overflow 128 bits after multiplication are truncated
to their low 128 bits rather than reported as an error, per the original
assignment spec.

## Known limitations

This preserves the behavior of the original submitted assembly except for
the correctness bugs fixed below, plus a couple of quirks worth knowing
about rather than silently "fixing", since fixing them would mean
guessing at intended behavior that was never specified:

- Every number you enter is echoed back as its raw high/low 64-bit words
  (`Low Bits: ... - High Bits: ...`) before the result is printed. This is
  leftover debug output from development, kept as-is since it doesn't
  affect correctness of the actual calculation.
- Non-digit input isn't rejected — it prints `invalid input!` but still
  proceeds to compute using whatever digits were parsed before the
  invalid character.

## What was fixed

Testing this against every sign combination (positive/negative on both
operands) turned up three real bugs in the original submission, on top of
just packaging the code:

- **Crash on every operation, not just `exit`.** `buffer: .space 100` in
  `.data` (100 not being a multiple of 8) left every variable declared
  after it — `low_store`, `high_store`, `sign`, `NUM1LO`, ... — sitting 4
  bytes off an 8-byte boundary. The `stgrl`/`lgrl` instructions used
  everywhere to load/store those turned out not to tolerate that
  misalignment under `qemu-s390x`, raising `SIGILL` on the very first one
  (storing `sign` inside `str_to_128bit`) — i.e. on the first number you
  typed. Fixed by re-`.align 8`-ing right after the buffer.
- **`exit` didn't actually exit.** `check_exit`'s early-return path did
  `leave 200` against its own `enter 8`, a mismatched stack unwind that
  corrupts the return address instead of returning cleanly — and even
  disregarding that, its result was never branched on by the caller, so
  the input loop had no way to stop on `exit` in the first place. Once the
  alignment crash above is fixed this is what you'd hit next. Fixed both:
  `leave 200` -> `leave 8`, and `main2` now actually checks the result and
  jumps to a clean `quit` label.
- **Wrong sign when the first operand is negative and the second is
  positive.** e.g. `-9 + 3` printed `6` instead of `-6`, and `-3 + 9`
  printed `-6` instead of `6`. In `DOSUM`'s `check_sign_sum_A_g_B` /
  `check_sign_sum_A_l_B`, the branch handling exactly that sign
  combination stored the wrong operand's sign into `RESSI` right before
  jumping to `SUB`. Fixed by storing the sign of whichever operand
  actually has the larger magnitude, in both branches.
- **Remainder printed with the wrong sign in 2 of 4 sign combinations**,
  e.g. `17 / -5` printed `remainder = -2` instead of `remainder = 2`. The
  remainder was displayed using the quotient's sign (`RESSI`) instead of
  the dividend's own sign (`NUM1SI`), which is the correct convention for
  truncating division (`a == b*q + r`, `r` matches the sign of `a`).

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
