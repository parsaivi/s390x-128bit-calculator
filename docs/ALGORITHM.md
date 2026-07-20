# Algorithm Notes

IBM z/Architecture (s390x) general-purpose registers are 64 bits wide, and
the arithmetic instructions (`agr`, `sgr`, `mlgr`, ...) operate on 64-bit or
128-bit-result operands at most. There is no native 128-bit *input*
operand for add/subtract/divide, so every 128-bit value here is carried as
a **sign + high 64 bits + low 64 bits** triple, and each operation is built
out of 64-bit primitives plus manual carry/borrow/overflow propagation.

This uses sign-magnitude, not two's complement: a separate sign word
(`NUM1SI`/`NUM2SI`/`RESSI`, 0 = positive, 1 = negative) is tracked alongside
an unsigned 128-bit magnitude in the high/low word pair. Two's complement
would need only 128 bits total; sign-magnitude was chosen so the same
add/subtract/multiply/divide primitives work uniformly on the magnitude
regardless of sign, at the cost of having to special-case sign combination
in software (see Addition/Subtraction below).

## Decimal string -> 128-bit (`str_to_128bit`)

Reads the input string one byte at a time. For each digit `d`:

1. Multiply the current (high, low) pair by 10 using `mlgr`, which computes
   a full 64x64->128 product natively (this is the one place s390x's
   existing 128-bit *result* support is used directly).
2. Add `d` into the low word, propagating carry into the high word if the
   addition overflows 64 bits (detected by comparing the sum against one of
   the addends with `clgr`).

A leading `-` sets the sign word and is skipped before the digit loop.

## Addition / Subtraction (`DOSUM`, called from both `+` and `-`)

Because values are sign-magnitude, `a + b` isn't a single machine op when
signs differ — it has to become either magnitude addition or magnitude
subtraction depending on the signs and *relative magnitude* of the two
operands (to know which one to subtract from which and what sign the
result takes). `DOSUM` first compares magnitudes (high word, then low word
if high words are equal) and signs, and branches to:

- `SUM`: same-sign case, magnitudes are just added — add the low words with
  `agr`, detect carry out via the CC (condition code) branch on `agr`, and
  add that carry into the high-word sum.
- `SUB`: opposite-sign case, the smaller magnitude is subtracted from the
  larger — subtract low words with `sgr`, and if that borrows (again
  detected via CC), decrement the high-word difference by one.
- `ZERO`: equal magnitude, opposite sign — result is defined as `0`.

Subtraction (`-`) is implemented by flipping `NUM2SI` and falling into the
same `DOSUM` path.

## Multiplication (`DOMUL`)

A full 128x128 product is 256 bits; this calculator keeps only the
low 128 bits of the result (the assignment spec explicitly allows
truncating overflow beyond 128 bits). It computes:

```
result.low  = low(a.low * b.low)
result.high = high(a.low * b.low) + low(a.high * b.low) + low(a.low * b.high)
```

using three 64x64->128 `mlgr` multiplies (again relying on z/Architecture's
native 128-bit *product*) and summing the cross terms into the high word.
The `a.high * b.high` term is dropped entirely since it only ever
contributes to bits 128 and above.

## Division (`DODIV`)

Long division implemented as a 128-iteration bit-serial restoring divider
(`FOR64BITHI` for the dividend's high word, then `FOR64BITLO` for the low
word), the same shape used by hardware dividers: for each bit position,
from most significant to least significant,

1. Shift the running remainder left by 1, bringing in the next dividend
   bit.
2. If the remainder is >= the divisor, subtract the divisor from it and
   set the corresponding quotient bit.

Quotient and remainder are each built up across the two 64-bit halves.
Sign of the quotient follows the usual division rule (negative iff exactly
one operand is negative); the remainder's sign is not separately tracked.

## 128-bit -> decimal string (`numbers_to_string`, `divide_by_10`)

Printing reverses the parsing process: repeatedly divide the 128-bit value
by 10, take the remainder as the next (least-significant) decimal digit,
until the value reaches zero, then reverse the collected digits.

The division by the small constant 10 is *not* done with the general
`DODIV` divider. Instead `divide_by_10` is a specialized bit-serial
division tailored to a single-word (well under 64-bit) divisor: it walks
the 128-bit dividend from bit 127 down to bit 0, maintains a running
remainder that never exceeds ~13 (so it fits in a scalar register), and
whenever that remainder reaches >= 10, subtracts 10 and sets the matching
quotient bit. This avoids the overhead of the general two-halves divider
for what is always divide-by-10.
