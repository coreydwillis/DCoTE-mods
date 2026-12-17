# Compiled scripts (`.bin`)

> The layout of a compiled script: a small program for the game's stack-based script VM.

Each script in a [bundle](script-bundle.md) is a small program for the game's stack-based script VM. sucklead worked
out this format; their decompiler and compiler (DCoTETools) implement it. This page describes it independently.

All integers are little-endian. Text is Windows-1252.

## File layout

| Offset | Size | Field |
|---|---|---|
| `0x000` | 256 | Script path, NUL-terminated, e.g. `gamescripts\<level>\<name>.hfs`. The rest of the 256 bytes is filler; the original compiler left `0xCD`, which is MSVC's uninitialised-heap pattern |
| `0x100` | 4 | Length of the code section in bytes |
| `0x104` | 4 | Offset of the code section. It is always `0x114` |
| `0x108` | 4 | Number of values in the value table |
| `0x10C` | 4 | **Base address**: the address of the first value. Normally `760` |
| `0x110` | 4 | Offset of the value table |
| `0x114` | n | Code (opcodes) |
| ... | | Value table, then the data that values point to |

## Addresses: values and functions share one number space

A 16-bit operand refers either to a value or to a function. Numbers below the base address are function IDs; numbers
at or above it are values. Value *i* (counting from 0) has address `base + i`.

The function IDs come from the engine's function table. The game's `FunctionTable.bin` holds 760 of them: for each id,
the exe handler it runs and its number of arguments. sucklead's `functiontable.csv` names 584 of them, and `dcotemod`
adds 89 more found in the exe (see [research](../research.md#functions-missing-from-the-table)). `dcotemod functions`
prints the table.

## Value table

Each entry starts with a type byte:

| Type | Name | Entry | Data it points to |
|---|---|---|---|
| 1 | Float | 4 bytes: the IEEE-754 single itself | |
| 2 | Int | 4 bytes: the int32 itself | |
| 3 | String | 4-byte file offset | NUL-terminated text |
| 5 | Character | 4-byte file offset | int32 (a handle, `-1` in the file), one zero byte, a NUL-terminated name (`UnsetCharacter` if not set), then an int32 |
| 7 | Point | 4-byte file offset | 3 floats: x, y, z |
| 8 | Quaternion | 4-byte file offset | 4 floats |

Values 0 and 1 are always Characters: **Me**, the character the script runs on, and **Player**. Every other entry is a
variable or a constant of the script.

## Opcodes

Each opcode is one byte. Some opcodes take a 16-bit operand.

| Byte | Name | Operand | Effect |
|---|---|---|---|
| 1 | PUSH | address | Push a value. Or, if the address is below the base address, push a function ID |
| 2 | GETTOP | address | Copy the top of the stack into the value at that address. This is assignment |
| 3 | DISCARD | | Pop and drop the top of the stack. It ends a statement whose result is unused |
| 4 | PRINT | | `Print(...)`: debug output |
| 5 | JMP | code offset | Jump unconditionally |
| 6 | JMPF | code offset | Pop the top of the stack and jump if it is false |
| 7 | CONCAT | | `+`. It also joins strings |
| 8 | JUMPTARGET | code offset | A marker at the destination of an `if` or `else` jump. Its operand is the address of the jump that leads to it |
| 9 | FUNCTION | | Pop a function ID and call that function with the arguments pushed before it, then push its result |
| 10 | MINUS | | `-` |
| 11 | DIVIDE | | `/` |
| 12 | MULTIPLY | | `*` |
| 13 | LESS_THAN | | `<` |
| 14 | LESS_THAN_OR_EQUAL | | `<=` |
| 15 | MORE_THAN | | `>` |
| 16 | MORE_THAN_OR_EQUAL | | `>=` |
| 17 | NOT_EQUAL | | `!=` |
| 18 | EQUAL | | `==` |
| 19 | NEG | | Unary `-` |
| 21 | NOT | | `!` |
| 22 | AND | | `&&` |
| 23 | OR | | `\|\|` |

Jump operands are byte offsets from the start of the code section.

### Example

A call statement `F(a, b);`, where `F` is a function:

```
PUSH  a         ; arguments, left to right
PUSH  b
PUSH  <id of F> ; an address below the base address, so it is a function ID
FUNCTION
DISCARD         ; result not used
```

An assignment `x = F(a);` ends with `GETTOP x` followed by `DISCARD`.

`while (c) { body }` compiles to the following:

```
top:  <c>  JMPF end   <body>  JMP top
end:
```

`if (c) { A } else { B }` compiles to the following:

```
<c>  JMPF t1  <A>  JMP t2  JUMPTARGET(t1)  <B>  JUMPTARGET(t2)
```

## Old compiler

A few scripts, all in `06_refinery_explosion`, were built by an earlier version of the compiler. Their base address
is lower: 430 and 605 have been seen. A base address of 605 means the script uses the game's older function table, with
other function numbers. `dcotemod decompile` gives its calls today's names (see
[the older function table](../research.md#the-older-function-table)). `dcotemod extract` keeps the game's own `.bin` for
any script it can't decompile.

## Seeing it for yourself

```powershell
dcotemod disasm work\bin\gamescripts\<level>\<script>.bin
```

This prints the header, every value (decoded) and every opcode, with function names filled in from the function
table.

## Related

- [Script bundles (.bat)](script-bundle.md)
- [The script language](../scripting.md)
- [Command reference: inspection](../commands.md#inspection)
