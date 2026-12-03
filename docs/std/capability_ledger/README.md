# Capability ledger

One row per capability the Vetra library must offer, derived by comparing the standard libraries of C, C++, Java, Python, JavaScript, TypeScript, Go, Rust, R, Fortran and
other languages with what exists in `vetra/vdk/vre/vlib`. What is migrated is the functionality, not the module: **one capability, one Vetra implementation**, however many
languages offer it. The per name ledger in `docs/std/ledger` is an input (its `raw` dumps and rows) and is not edited.

## Files and owners
Each file has one owner, who alone edits it. They can be merged into one table once complete.

| File | Owner | Areas of `docs/std/ledger` |
| :--- | :--- | :--- |
| `system.vcf` | `_base` system packages | files, io, streams, os, processes, signals, threads, async, sync, memory, time, errors, regex, encoding, serialization, terminal, cli, locale, unicode |
| `structures.vcf` | `_base/{algorithm,container,math}` | containers, algorithms, iterators, functional, types, reflection, strings, text, formatting, numbers, math, random, hashing |
| `services.vcf` | `stdlib` families | db, sql, net, http, crypto, compression, graphics, image, audio, ml, testing, logging, build, ffi, other, unmapped |

A row that turns out to belong to another owner is not implemented: record it with status `handed` and the owner in `notes`, and tell the coordinator.

## Format
VCF/1 text: `[meta]`, `[capabilities]`, rows `@row: a | b | c`, a backslash written twice and a pipe as backslash pipe. Columns:

`capability | package | name | signature | sources | status | file | notes`

- `capability`: unique snake_case key describing the function, no language or library names.
- `package`, `name`: where it lives in Vetra (path under `vlib`) and what it is called.
- `sources`: short list of `language:unit.name` that offer it (a few representatives, not every duplicate).
- `status`: `present` (existed, body checked to be real), `written` (new, never compiled), `partial`, `missing`, `closed` (fails closed: needs support that does not exist),
  `excluded` (language specific mechanics with no function to adapt; give the reason), `handed`.
- Nothing is `built` or `tested` until a compiler and tests have shown it.

## Rules
1. Before writing, search all of `vlib` for the function under any name. Extend or reuse; never add a second implementation.
2. Implement from the described behaviour. Do not copy or transliterate another library's source.
3. Function based snake_case names; no names of other languages or libraries, no digits or phase words used as version markers.
4. Nested modules with `vpi.vtra` facades.
5. No imitation bodies. What cannot be done fails closed and is recorded as `closed`.
6. Use only constructs the current compiler accepts (see `docs/audit/notes/compiler-status.md`); `$sys_call` only with a constant call number.
7. Work derived from `docs/adv-math-calc` stays out.
