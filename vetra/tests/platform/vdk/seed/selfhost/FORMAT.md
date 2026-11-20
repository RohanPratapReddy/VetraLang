# tests/platform/vdk/seed/selfhost : seed workloads for self-hosting bring-up 

Three Vetra-0 programs that primitive must compile and run correctly; later they are also the first things the self-hosted compiler
(written in Vetra-0) is checked against.

| program | what it does | inputs / expectation |
| :-- | :-- | :-- |
| `lexer.vtra` | a tiny lexer: reads a Vetra-0 file (argv[1] if given, else stdin), prints `I <fnv1a-64 hex>` for each identifier and `tokens=<N>` | `in/lex_*.src` (end_to_end programs, the lexer's own source, edge cases), expectation `in/lex_*.exp` |
| `symtab_fnv.vtra` | open-addressing (1024 slots, linear probing) symbol table keyed by FNV-1a; prints `<id> <hash> <count>` per distinct word in first-seen order, then `distinct=<D> probes=<P>` | `in/sym_*.src` (words on stdin), expectation `in/sym_*.exp` |
| `elfhdr.vtra` | writes the 176-byte primitive ELF64 header (Ehdr + 2 Phdr, arch 3.1: ET_EXEC, EM_X86_64, entry 0x4000B0) to stdout | `elfhdr.exp` (176 bytes), plus `readelf -h` field checks |

Token definition of the lexer (identical in the awk oracle): identifier `[A-Za-z_][A-Za-z0-9_]*`; `$keyword` (a `$` followed by
identifier characters, not hashed); integer (a digit followed by identifier characters, so `0xFF_FF` and `0b1010` are one token);
string (to the next unescaped `"`); operators by longest match (`<&s >&s <- -> // <= >= == != && ||`, else one character);
whitespace, `# ...` and `/? ... ?/` are skipped. `true`, `false` and type names are plain identifiers.

Expected values are independent of the compiler: `gen.sh` computes them with an awk lexer / table emulation using the exact
64-bit routines of `../arith/u_sixty_four.awk`, and writes the header bytes from the arch 3.1 field table by hand. `sh gen.sh` regenerates
`in/` and `elfhdr.exp` (deterministic). The programs were additionally run through an independent Vetra-0 -> C++ translator
(scratch only) before any real compiler existed, and matched.
