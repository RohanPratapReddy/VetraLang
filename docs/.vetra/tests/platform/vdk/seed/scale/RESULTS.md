# Measurements of the primitive compiler stress ladder

Produced by `SCALE_FULL=1 SCALE_TABLE=... SCALE_BOUNDS=... sh tests/platform/vdk/seed/scale/run.sh` (release binary for every number; the debug
binary only for the code length and the symbol count). Every compiled program was run under `timeout 5` and its exit status equals the
status the generator computed independently; every rejection names a region the documented limits say is exceeded.

| item | value |
| :-- | :-- |
| host | KVM guest, Intel Xeon Gold 6230R @ 2.10 GHz, 6 vCPU, 23 GiB RAM |
| kernel | Linux 7.0.0-38-generic, x86-64 |
| binutils | GNU as 2.46, GNU ld 2.46 |
| awk | GNU Awk 5.3.2 (the generator uses POSIX features only) |
| shell | dash (POSIX sh) |
| timing | wall clock around `/usr/bin/time -v` (includes its start), one run per row, not averaged; RSS from `/usr/bin/time -v` |
| layer runtime | default about 1 min 35 s, `SCALE_FULL=1` about 2 min 45 s on this host |

Columns: "live symbols" = functions + buffers + locals + main (the generator's count, equal to the debug binary's `--dump-symbols` line count);
"string + buffer refs" = patch records that stay pending to the end (the compiler does not expose its fix-up count; the boundary
tables below pin the limits exactly); "code bytes" = `--dump-code` length; a row marked `(hint)` is the recompile at the arena size the
failing diagnostic suggested.

## Size ladder

Shapes: 5k = 1,000 functions, 15k = 3,000, 30k and 60k = 5,000, with 50 string-literal reads and 30 buffer references per 100 lines
(500 distinct literals per 1,000 lines; 20..40 buffer references per 100 lines). "dense" variants declare 5 or 6 locals per function
to push the live symbols past 16,384 and past 32,768. 120k and 240k lines exist only with `SCALE_FULL=1`.

| case | lines | live symbols | string + buffer refs | source bytes | arena MiB | exit | diagnostic | code bytes | compile ms | peak RSS KiB | run exit |
| :-- | --: | --: | --: | --: | --: | --: | :-- | --: | --: | --: | --: |
| 5k | 5168 | 3066 | 4000 | 220836 | 17 | 0 | ok | 192119 | 34 | 2560 | 105 |
| 5k | 5168 | 3066 | 4000 | 220836 | 34 | 0 | ok | 192119 | 44 | 4352 | 105 |
| 5k | 5168 | 3066 | 4000 | 220836 | 48 | 0 | ok | 192119 | 36 | 4352 | 105 |
| 5k | 5168 | 3066 | 4000 | 220836 | 64 | 0 | ok | 192119 | 40 | 4352 | 105 |
| 15k | 15368 | 9066 | 12000 | 663990 | 17 | 0 | ok | 576289 | 93 | 3584 | 163 |
| 15k | 15368 | 9066 | 12000 | 663990 | 34 | 0 | ok | 576289 | 87 | 5632 | 163 |
| 15k | 15368 | 9066 | 12000 | 663990 | 48 | 0 | ok | 576289 | 88 | 5632 | 163 |
| 15k | 15368 | 9066 | 12000 | 663990 | 64 | 0 | ok | 576289 | 85 | 5632 | 163 |
| 30k | 30000 | 15066 | 24000 | 1244400 | 17 | 0 | ok | 1090947 | 221 | 4864 | 92 |
| 30k | 30000 | 15066 | 24000 | 1244400 | 34 | 0 | ok | 1090947 | 184 | 6912 | 92 |
| 30k | 30000 | 15066 | 24000 | 1244400 | 48 | 0 | ok | 1090947 | 186 | 6912 | 92 |
| 30k | 30000 | 15066 | 24000 | 1244400 | 64 | 0 | ok | 1090947 | 188 | 6912 | 92 |
| 60k | 60000 | 15066 | 48000 | 2080994 | 17 | 0 | ok | 1871978 | 334 | 7040 | 93 |
| 60k | 60000 | 15066 | 48000 | 2080994 | 34 | 0 | ok | 1871978 | 351 | 8960 | 93 |
| 60k | 60000 | 15066 | 48000 | 2080994 | 48 | 0 | ok | 1871978 | 329 | 8960 | 93 |
| 60k | 60000 | 15066 | 48000 | 2080994 | 64 | 0 | ok | 1871978 | 329 | 9088 | 93 |
| 30k_dense | 30000 | 30066 | 24000 | 1559400 | 17 | 1 | [ERR_BOOT_002] symbol table full; --arena-mb 34 enlarges it (line 13386) | 1225947 | 99 | 4480 | - |
| 30k_dense (hint) | 30000 | 30066 | 24000 | 1559400 | 34 | 0 | ok | 1225947 | 230 | 7424 | 92 |
| 30k_dense | 30000 | 30066 | 24000 | 1559400 | 34 | 0 | ok | 1225947 | 206 | 7424 | 92 |
| 30k_dense | 30000 | 30066 | 24000 | 1559400 | 48 | 0 | ok | 1225947 | 216 | 7424 | 92 |
| 30k_dense | 30000 | 30066 | 24000 | 1559400 | 64 | 0 | ok | 1225947 | 250 | 7424 | 92 |
| 60k_dense | 60000 | 35066 | 48000 | 2500994 | 17 | 1 | [ERR_BOOT_002] symbol table full; --arena-mb 34 enlarges it (line 22483) | - | 126 | 5760 | - |
| 60k_dense (hint) | 60000 | 35066 | 48000 | 2500994 | 34 | 1 | [ERR_BOOT_002] symbol table full (maximum 32768 live symbols) (line 54945) | - | 304 | 9344 | - |
| 60k_dense | 60000 | 35066 | 48000 | 2500994 | 34 | 1 | [ERR_BOOT_002] symbol table full (maximum 32768 live symbols) (line 54945) | - | 338 | 9344 | - |
| 60k_dense | 60000 | 35066 | 48000 | 2500994 | 48 | 1 | [ERR_BOOT_002] symbol table full (maximum 32768 live symbols) (line 54945) | - | 304 | 9344 | - |
| 60k_dense | 60000 | 35066 | 48000 | 2500994 | 64 | 1 | [ERR_BOOT_002] symbol table full (maximum 32768 live symbols) (line 54945) | - | 303 | 9344 | - |
| 120k | 120000 | 24066 | 96000 | 3999448 | 17 | 1 | [ERR_BOOT_002] symbol table full; --arena-mb 34 enlarges it (line 61999) | 3620000 | 346 | 9088 | - |
| 120k (hint) | 120000 | 24066 | 96000 | 3999448 | 34 | 0 | ok | 3620000 | 922 | 13696 | 193 |
| 120k | 120000 | 24066 | 96000 | 3999448 | 34 | 0 | ok | 3620000 | 931 | 13696 | 193 |
| 120k | 120000 | 24066 | 96000 | 3999448 | 48 | 0 | ok | 3620000 | 888 | 13696 | 193 |
| 120k | 120000 | 24066 | 96000 | 3999448 | 64 | 0 | ok | 3620000 | 890 | 13696 | 193 |
| 240k | 240000 | 24066 | 192000 | 7425644 | 17 | 1 | [ERR_BOOT_002] source buffer full; --arena-mb 31 would suffice (line 0) | 6885627 | 28 | 7168 | - |
| 240k (hint) | 240000 | 24066 | 192000 | 7425644 | 31 | 1 | [ERR_BOOT_002] symbol table full; --arena-mb 34 enlarges it (line 85989) | 6885627 | 530 | 13952 | - |
| 240k | 240000 | 24066 | 192000 | 7425644 | 34 | 1 | [ERR_BOOT_002] patch table full; --arena-mb 64 enlarges it (line 163042) | 6885627 | 1210 | 19072 | - |
| 240k (hint) | 240000 | 24066 | 192000 | 7425644 | 64 | 0 | ok | 6885627 | 2510 | 22144 | 219 |
| 240k | 240000 | 24066 | 192000 | 7425644 | 48 | 1 | [ERR_BOOT_002] patch table full; --arena-mb 64 enlarges it (line 230205) | 6885627 | 2344 | 21504 | - |
| 240k (hint) | 240000 | 24066 | 192000 | 7425644 | 64 | 0 | ok | 6885627 | 2451 | 22272 | 219 |
| 240k | 240000 | 24066 | 192000 | 7425644 | 64 | 0 | ok | 6885627 | 2438 | 22400 | 219 |

Largest program that compiles at each arena size (from the table; the compiler stops at the first documented limit):

| arena MiB | largest ladder program that compiled | compile ms | peak RSS KiB | what stopped the next one |
| --: | :-- | --: | --: | :-- |
| 17 | 60k lines, 5,000 functions, 15,066 symbols, 48,000 refs, 2.08 MB source, 1.87 MB code (and a 4,194,304-byte source with 4.4 MB code, see below) | 352 | 7,040 | symbols (16,384), patch table (65,535), source (4 MiB) |
| 34 | 120k lines, 24,066 symbols, 96,000 refs, 4.0 MB source, 3.6 MB code | 905 | 13,696 | patch table at 131,071 |
| 48 | 120k lines (same); 240k lines fails at the patch table (185,087) | 909 | 13,696 | patch table |
| 64 | 240k lines, 24,066 symbols, 192,000 refs, 7.4 MB source, 6.9 MB code | 2,568 | 22,400 | the ceilings of the next table (246,783 refs, 32,768 symbols, 15.8 MB source, 31.6 MB code) |

## Symbol ceiling (padding locals in main give the exact count)

| case | lines | live symbols | string + buffer refs | source bytes | arena MiB | exit | diagnostic | code bytes | compile ms | peak RSS KiB | run exit |
| :-- | --: | --: | --: | --: | --: | --: | :-- | --: | --: | --: | --: |
| syms16384 | 2215 | 16384 | 1600 | 455983 | 17 | 0 | ok | 255757 | 45 | 2816 | 227 |
| syms16385 | 2215 | 16385 | 1600 | 456008 | 17 | 1 | [ERR_BOOT_002] symbol table full; --arena-mb 34 enlarges it (line 2183) | 255769 | 44 | 2688 | - |
| syms16385 (hint) | 2215 | 16385 | 1600 | 456008 | 34 | 0 | ok | 255769 | 59 | 4864 | 227 |
| syms32768 | 2871 | 32768 | 1600 | 868207 | 17 | 1 | [ERR_BOOT_002] symbol table full; --arena-mb 34 enlarges it (line 2183) | 452365 | 52 | 3200 | - |
| syms32768 (hint) | 2871 | 32768 | 1600 | 868207 | 34 | 0 | ok | 452365 | 57 | 5376 | 227 |
| syms32769 | 2871 | 32769 | 1600 | 868232 | 17 | 1 | [ERR_BOOT_002] symbol table full; --arena-mb 34 enlarges it (line 2183) | - | 51 | 3200 | - |
| syms32769 (hint) | 2871 | 32769 | 1600 | 868232 | 34 | 1 | [ERR_BOOT_002] symbol table full (maximum 32768 live symbols) (line 2839) | - | 57 | 5376 | - |
| syms32768 | 2871 | 32768 | 1600 | 868207 | 34 | 0 | ok | 452365 | 61 | 5376 | 227 |
| syms32769 | 2871 | 32769 | 1600 | 868232 | 34 | 1 | [ERR_BOOT_002] symbol table full (maximum 32768 live symbols) (line 2839) | - | 60 | 5376 | - |
| syms32768 | 2871 | 32768 | 1600 | 868207 | 48 | 0 | ok | 452365 | 61 | 5376 | 227 |
| syms32769 | 2871 | 32769 | 1600 | 868232 | 48 | 1 | [ERR_BOOT_002] symbol table full (maximum 32768 live symbols) (line 2839) | - | 60 | 5376 | - |
| syms32768 | 2871 | 32768 | 1600 | 868207 | 64 | 0 | ok | 452365 | 59 | 5376 | 227 |
| syms32769 | 2871 | 32769 | 1600 | 868232 | 64 | 1 | [ERR_BOOT_002] symbol table full (maximum 32768 live symbols) (line 2839) | - | 60 | 5376 | - |
| syms16385 | 2215 | 16385 | 1600 | 456008 | 34 | 0 | ok | 255769 | 43 | 4864 | 227 |

## Patch table (references = string literals + buffer addresses; function-name pool is separate)

Main last (the call to main from the start stub stays pending until main ends): cap - 1 references fit. Main first: cap references fit.
Forward calls apparently stop counting once the callee is defined (inferred from these boundaries), so only forward calls pending at once count.

| case | lines | live symbols | string + buffer refs | source bytes | arena MiB | exit | diagnostic | code bytes | compile ms | peak RSS KiB | run exit |
| :-- | --: | --: | --: | --: | --: | --: | :-- | --: | --: | --: | --: |
| refs65535/last | 12022 | 2066 | 65535 | 2064980 | 17 | 0 | ok | - | 162 | 7552 | 175 |
| refs65536/last | 12022 | 2066 | 65536 | 2064778 | 17 | 1 | [ERR_BOOT_002] patch table full; --arena-mb 34 enlarges it (line 11916) | - | 161 | 7552 | - |
| refs65536/last (hint) | 12022 | 2066 | 65536 | 2064778 | 34 | 0 | ok | - | 172 | 9088 | 122 |
| refs65536/first | 12022 | 2066 | 65536 | 2064778 | 17 | 0 | ok | - | 179 | 7552 | 122 |
| refs65537/first | 12022 | 2066 | 65537 | 2065105 | 17 | 1 | [ERR_BOOT_002] patch table full; --arena-mb 34 enlarges it (line 12020) | - | 172 | 7552 | - |
| refs65537/first (hint) | 12022 | 2066 | 65537 | 2065105 | 34 | 0 | ok | - | 165 | 9088 | 103 |
| refs131071/last | 22945 | 2066 | 131071 | 4065796 | 34 | 0 | ok | - | 307 | 14592 | 11 |
| refs131072/last | 22945 | 2066 | 131072 | 4065549 | 34 | 1 | [ERR_BOOT_002] patch table full; --arena-mb 64 enlarges it (line 22839) | - | 319 | 14464 | - |
| refs131072/last (hint) | 22945 | 2066 | 131072 | 4065549 | 64 | 0 | ok | - | 323 | 14592 | 121 |
| refs131072/first | 22945 | 2066 | 131072 | 4065549 | 34 | 0 | ok | - | 330 | 14592 | 121 |
| refs131073/first | 22945 | 2066 | 131073 | 4066296 | 34 | 1 | [ERR_BOOT_002] patch table full; --arena-mb 64 enlarges it (line 22943) | - | 307 | 14464 | - |
| refs131073/first (hint) | 22945 | 2066 | 131073 | 4066296 | 64 | 0 | ok | - | 321 | 14592 | 97 |
| refs185087/last | 31947 | 2066 | 185087 | 5715234 | 48 | 0 | ok | - | 431 | 19072 | 104 |
| refs185088/last | 31948 | 2066 | 185088 | 5714871 | 48 | 1 | [ERR_BOOT_002] patch table full; --arena-mb 64 enlarges it (line 31842) | - | 457 | 18944 | - |
| refs185088/last (hint) | 31948 | 2066 | 185088 | 5714871 | 64 | 0 | ok | - | 429 | 19072 | 247 |
| refs185088/first | 31948 | 2066 | 185088 | 5714871 | 48 | 0 | ok | - | 446 | 19072 | 247 |
| refs185089/first | 31948 | 2066 | 185089 | 5715621 | 48 | 1 | [ERR_BOOT_002] patch table full; --arena-mb 64 enlarges it (line 31946) | - | 436 | 19072 | - |
| refs185089/first (hint) | 31948 | 2066 | 185089 | 5715621 | 64 | 0 | ok | - | 437 | 19072 | 122 |
| refs246783/last | 42230 | 2066 | 246783 | 7599717 | 64 | 0 | ok | - | 560 | 24192 | 21 |
| refs246784/last | 42230 | 2066 | 246784 | 7599192 | 64 | 1 | [ERR_BOOT_002] patch table full; --arena-mb 64 is the maximum (line 42124) | - | 574 | 24064 | - |
| refs246784/first | 42230 | 2066 | 246784 | 7599192 | 64 | 0 | ok | - | 560 | 24192 | 135 |
| refs246785/first | 42230 | 2066 | 246785 | 7599081 | 64 | 1 | [ERR_BOOT_002] patch table full; --arena-mb 64 is the maximum (line 42228) | - | 569 | 24192 | - |
| refs1100/first | 5168 | 2066 | 1100 | 115527 | 17 | 0 | ok | - | 30 | 2176 | 123 |
| refs65000/last | 11933 | 2066 | 65000 | 2048787 | 17 | 0 | ok | - | 175 | 7552 | 116 |

## Source size with a real large program (about 4 MiB of generated Vetra-0, padded with a trailing comment to the exact byte count)

| case | lines | live symbols | string + buffer refs | source bytes | arena MiB | exit | diagnostic | code bytes | compile ms | peak RSS KiB | run exit |
| :-- | --: | --: | --: | --: | --: | --: | :-- | --: | --: | --: | --: |
| src_base | 184741 | 12066 | 55422 | 4081242 | 17 | 0 | ok | 4400196 | 403 | 11520 | 36 |
| src4194303 | 184741 | 12066 | 55422 | 4194303 | 17 | 0 | ok | 4400196 | 380 | 11648 | 36 |
| src4194304 | 184741 | 12066 | 55422 | 4194304 | 17 | 0 | ok | 4400196 | 380 | 11648 | 36 |
| src4194305 | 184741 | 12066 | 55422 | 4194305 | 17 | 1 | [ERR_BOOT_002] source buffer full; --arena-mb 18 would suffice (line 0) | 4400196 | 25 | 4096 | - |
| src4194305 (hint) | 184741 | 12066 | 55422 | 4194305 | 18 | 0 | ok | 4400196 | 408 | 11648 | 36 |
| src8388607 | 184741 | 12066 | 55422 | 8388607 | 34 | 0 | ok | 4400196 | 470 | 17792 | 36 |
| src8388608 | 184741 | 12066 | 55422 | 8388608 | 34 | 0 | ok | 4400196 | 452 | 17792 | 36 |
| src8388609 | 184741 | 12066 | 55422 | 8388609 | 34 | 1 | [ERR_BOOT_002] source buffer full; --arena-mb 35 would suffice (line 0) | 4400196 | 28 | 8192 | - |
| src8388609 (hint) | 184741 | 12066 | 55422 | 8388609 | 35 | 0 | ok | 4400196 | 534 | 17792 | 36 |
| src11845631 | 184741 | 12066 | 55422 | 11845631 | 48 | 0 | ok | 4400196 | 441 | 21248 | 36 |
| src11845632 | 184741 | 12066 | 55422 | 11845632 | 48 | 0 | ok | 4400196 | 423 | 21248 | 36 |
| src11845633 | 184741 | 12066 | 55422 | 11845633 | 48 | 1 | [ERR_BOOT_002] source buffer full; --arena-mb 49 would suffice (line 0) | 4400196 | 30 | 11520 | - |
| src11845633 (hint) | 184741 | 12066 | 55422 | 11845633 | 49 | 0 | ok | 4400196 | 444 | 21248 | 36 |
| src15794175 | 184741 | 12066 | 55422 | 15794175 | 64 | 0 | ok | 4400196 | 450 | 25088 | 36 |
| src15794176 | 184741 | 12066 | 55422 | 15794176 | 64 | 0 | ok | 4400196 | 459 | 25088 | 36 |
| src15794177 | 184741 | 12066 | 55422 | 15794177 | 64 | 1 | [ERR_BOOT_002] source is 15794177 bytes; --arena-mb 64 is the maximum and is not enough (l | 4400196 | 36 | 15360 | - |
| src8388608 | 184741 | 12066 | 55422 | 8388608 | 17 | 1 | [ERR_BOOT_002] source buffer full; --arena-mb 34 would suffice (line 0) | 4400196 | 29 | 8192 | - |
| src8388608 (hint) | 184741 | 12066 | 55422 | 8388608 | 34 | 0 | ok | 4400196 | 415 | 17792 | 36 |

## Code, data and address-space boundaries

| case | arena MiB | result | detail |
| :-- | --: | :-- | :-- |
| code.model | - | info | 13 bytes per +1 term, 8 per statement, 195 fixed |
| code.arena17.max_terms | 17 | 641315 terms | region 8388608 bytes; model code at the limit 8388602 |
| code.arena34.max_terms | 34 | 1282646 terms | region 16777216 bytes; model code at the limit 16777209 |
| code.arena48.max_terms | 48 | 1810930 terms | region 23687168 bytes; model code at the limit 23687165 |
| code.arena64.max_terms | 64 | 2414683 terms | region 31584256 bytes; model code at the limit 31584250 |
| data.arena17.max_literal | 17 | 2097146 bytes + NUL | region 2097152 bytes, unused at the limit: 5 |
| data.arena34.max_literal | 34 | 4194298 bytes + NUL | region 4194304 bytes, unused at the limit: 5 |
| data.arena48.max_literal | 48 | 5922810 bytes + NUL | region 5922816 bytes, unused at the limit: 5 |
| data.arena64.max_literal | 64 | 7897082 bytes + NUL | region 7897088 bytes, unused at the limit: 5 |
| ulimit.arena17.minimum | 17 | 18656 KiB | arena 17408 KiB, binary + stack 1248 KiB |
| ulimit.arena34.minimum | 34 | 36064 KiB | arena 34816 KiB, binary + stack 1248 KiB |
| ulimit.arena48.minimum | 48 | 50408 KiB | arena 49160 KiB, binary + stack 1248 KiB |
| ulimit.arena64.minimum | 64 | 66796 KiB | arena 65548 KiB, binary + stack 1248 KiB |

The code limit is hit exactly where the linear model (8 bytes per statement, 13 bytes per `+1` term, 195 fixed bytes) says: the largest
chain compiles, one more term is rejected with `code buffer full`. The data limit leaves only 5 unused bytes of the region (the string
pool alignment). `ulimit -v` needs the arena plus 1,248 KiB (binary, stack, kernel mappings); below that the compiler fails cleanly
with `[ERR_BOOT_002] cannot map arena`, exit 1, never a signal.

## Findings

No compiler defect was found: no crash, no wrong output, no wrong limit message in any of the programs above. Observations that are not
defects (recorded so the owner can decide):

1. The symbol-table message `symbol table full; --arena-mb 34 enlarges it` claims no sufficiency (documented), and it indeed does not suffice
   for programs over 32,768 live symbols: the 60k_dense program (35,066 symbols) is told "34" at 17 MiB and then "maximum 32768 live symbols"
   at 34. The number is truthful as "enlarges", but it is a hint that cannot make that program compile.
2. Source-size diagnostics carry `line 0` (the whole input is measured before any token is read), e.g.
   `source buffer full; --arena-mb 18 would suffice (line 0)`. The hint number is exact: the smallest sufficient arena in every case tested.
3. The 240k-line program at 17 MiB is told `--arena-mb 31 would suffice` for the source region; that is true for the source, and the
   recompile at 31 then stops at the symbol table, as the model predicts. A "would suffice" hint is only about the named region.
