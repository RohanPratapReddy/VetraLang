# Derivatives Catalog — 16-bit Pattern Id Map

> Every pattern in [derivatives.md](./derivatives.md) has a permanent **16-bit id** (2 bytes). The id lives in the **low 2 bytes of a 4-byte channel word**; the **high 2 bytes are a bank number** that is `0x0000` for this catalog and is the extension mechanism for patterns that appear in the future. This file defines the layout, the domain blocks, the reserved ranges and the rules for adding patterns. It is generated together with the catalog; the registry itself is [derivatives.csv](./derivatives.csv) and the block table is [derivatives-domains.csv](./derivatives-domains.csv).

## 1. Word layout

```text
 31                16 15        8 7         0
+--------------------+-----------+-----------+
|  bank (16 bits)    |  block(8) |  slot(8)  |
+--------------------+-----------+-----------+
                      \_____ pattern id (16 bits) _____/
```

| Field | Bits | Meaning |
|:---|:---:|:---|
| `bank` | 31..16 | extension bank. `0x0000` = this core catalog. `0x0001`-`0xFFFE` = future banks (each is another full 65,536-id catalog with the same block layout). `0xFFFF` = invalid / none. |
| `block` | 15..8 | domain block (256 ids). The domain of a pattern is `block` looked up in the table below. |
| `slot` | 7..0 | position inside the block. |

Only the **low 2 bytes** are needed to name any pattern of the core catalog: `pid = word & 0xFFFF`. A consumer that only knows 16-bit ids ignores the high half; a consumer that supports banks reads `word >> 16` first.

```vetra
$struct: PatternWord { u16 bank; u16 pid; }                      # 4-byte channel word (little-endian: pid first)
$fn:"pattern_word"(u16 bank, u16 pid) -> u32 { $ret ((bank as u32) << 16) | (pid as u32); }
$fn:"pattern_pid"(u32 word) -> u16 { $ret (word & 0xFFFFu32) as u16; }
$fn:"pattern_bank"(u32 word) -> u16 { $ret (word >> 16u32) as u16; }
$fn:"pattern_block"(u16 pid) -> u8 { $ret (pid >> 8u16) as u8; }       # domain block
$fn:"pattern_slot"(u16 pid) -> u8 { $ret (pid & 0x00FFu16) as u8; }    # slot in block
```

## 2. Domain blocks (core bank 0)

The 65,536 ids are split into 256 blocks of 256. 240 blocks are assigned to the 29 domains below (sizes chosen for the expected size of each field); the last 16 blocks are reserved.

| Domain | Name | Blocks | Id range | Capacity | In block | In overflow | Free in block | Filled |
|:---|:---|---:|:---|---:|---:|---:|---:|---:|
| `CALC` | Calculus rules and elementary functions | `0x00`-`0x0B` | `0x0000`-`0x0BFF` | 3,072 | 2,082 | 0 | 990 | 67.8% |
| `SPEC` | Special functions | `0x0C`-`0x17` | `0x0C00`-`0x17FF` | 3,072 | 1,991 | 0 | 1,081 | 64.8% |
| `ML` | Machine learning, autodiff and framework rules | `0x18`-`0x27` | `0x1800`-`0x27FF` | 4,096 | 3,796 | 0 | 300 | 92.7% |
| `LA` | Vectors, matrices and tensors | `0x28`-`0x35` | `0x2800`-`0x35FF` | 3,584 | 3,196 | 0 | 388 | 89.2% |
| `VC` | Vector calculus, tensor calculus and coordinate systems | `0x36`-`0x3F` | `0x3600`-`0x3FFF` | 2,560 | 1,238 | 0 | 1,322 | 48.4% |
| `GEO` | Geometry: curves, surfaces, conics, polytopes, transformations | `0x40`-`0x4D` | `0x4000`-`0x4DFF` | 3,584 | 3,224 | 0 | 360 | 90.0% |
| `ODE` | Ordinary differential equations | `0x4E`-`0x57` | `0x4E00`-`0x57FF` | 2,560 | 1,741 | 0 | 819 | 68.0% |
| `PDE` | Partial differential equations and mathematical physics equations | `0x58`-`0x61` | `0x5800`-`0x61FF` | 2,560 | 1,747 | 0 | 813 | 68.2% |
| `NT` | Number theory and prime number theory | `0x62`-`0x70` | `0x6200`-`0x70FF` | 3,840 | 3,081 | 0 | 759 | 80.2% |
| `ALG` | Algebra: polynomials, multivariate algebra, identities | `0x71`-`0x78` | `0x7100`-`0x78FF` | 2,048 | 1,630 | 0 | 418 | 79.6% |
| `MV` | Multivariable calculus and optimization | `0x79`-`0x83` | `0x7900`-`0x83FF` | 2,816 | 2,717 | 0 | 99 | 96.5% |
| `COMB` | Permutations, combinations and combinatorics | `0x84`-`0x8C` | `0x8400`-`0x8CFF` | 2,304 | 1,659 | 0 | 645 | 72.0% |
| `PROB` | Probability and statistics | `0x8D`-`0x96` | `0x8D00`-`0x96FF` | 2,560 | 2,560 | 1,425 | 0 | 100.0% |
| `SEQ` | Sequences and series | `0x97`-`0x9E` | `0x9700`-`0x9EFF` | 2,048 | 910 | 0 | 1,138 | 44.4% |
| `P_MECH` | Physics: classical mechanics, kinematics (translational and rotational), dynamics | `0x9F`-`0xA7` | `0x9F00`-`0xA7FF` | 2,304 | 1,806 | 0 | 498 | 78.4% |
| `P_OPT` | Physics: optics | `0xA8`-`0xAC` | `0xA800`-`0xACFF` | 1,280 | 842 | 0 | 438 | 65.8% |
| `P_THERM` | Physics: thermodynamics and statistical mechanics | `0xAD`-`0xB3` | `0xAD00`-`0xB3FF` | 1,792 | 1,720 | 0 | 72 | 96.0% |
| `P_ELEC` | Physics: electricity and circuits | `0xB4`-`0xB8` | `0xB400`-`0xB8FF` | 1,280 | 995 | 0 | 285 | 77.7% |
| `P_EM` | Physics: electrodynamics | `0xB9`-`0xBF` | `0xB900`-`0xBFFF` | 1,792 | 1,531 | 0 | 261 | 85.4% |
| `P_GRAV` | Physics: gravitation, relativity and astrophysics | `0xC0`-`0xC4` | `0xC000`-`0xC4FF` | 1,280 | 1,015 | 0 | 265 | 79.3% |
| `P_QM` | Physics: quantum mechanics | `0xC5`-`0xCC` | `0xC500`-`0xCCFF` | 2,048 | 1,795 | 0 | 253 | 87.6% |
| `P_FLUID` | Physics: fluids, waves, acoustics, solids and materials | `0xCD`-`0xD3` | `0xCD00`-`0xD3FF` | 1,792 | 1,394 | 0 | 398 | 77.8% |
| `CHEMENG` | Chemistry, biology, engineering, control and signals | `0xD4`-`0xD8` | `0xD400`-`0xD8FF` | 1,280 | 668 | 0 | 612 | 52.2% |
| `NUM` | Numerical analysis and optimization methods | `0xD9`-`0xDE` | `0xD900`-`0xDEFF` | 1,536 | 1,507 | 0 | 29 | 98.1% |
| `FIN` | Finance and economics | `0xDF`-`0xE1` | `0xDF00`-`0xE1FF` | 768 | 342 | 0 | 426 | 44.5% |
| `TRANS` | Integral transforms (Fourier, Laplace, Z, Mellin, Hankel) | `0xE2`-`0xE4` | `0xE200`-`0xE4FF` | 768 | 413 | 0 | 355 | 53.8% |
| `ANAL` | Analysis: functional, complex, measure, convex, fractional | `0xE5`-`0xE9` | `0xE500`-`0xE9FF` | 1,280 | 1,280 | 0 | 0 | 100.0% |
| `GFX` | Computer graphics, robotics, geodesy and navigation | `0xEA`-`0xEC` | `0xEA00`-`0xECFF` | 768 | 324 | 0 | 444 | 42.2% |
| `INFO` | Cryptography, coding and information theory | `0xED`-`0xEF` | `0xED00`-`0xEFFF` | 768 | 332 | 0 | 436 | 43.2% |
| `RESV` | Reserved for future patterns and experimental ids | `0xF0`-`0xFF` | `0xF000`-`0xFFFF` | 4,096 | 0 | 0 | 4,096 | 0.0% |

Totals: **48,961** patterns; **47,536** in their domain blocks, **1,425** in the overflow range `0xF000`-`0xF7FF` (domains that outgrew their blocks keep their logical domain in the registry `domain` column; `0xF000`-`0xF7FF` has 623 ids left); `0xF800`-`0xFFFF` (2,048 ids) is still reserved.

## 3. Reserved ranges (`0xF000`-`0xFFFF`)

| Range | Use |
|:---|:---|
| `0xF000`-`0xF7FF` | future core patterns: new patterns that do not fit a domain or domains that outgrow their blocks (promoted into a domain block when a bank is next re-laid-out) |
| `0xF800`-`0xFBFF` | site-local / project-local patterns (never promoted; safe for private catalogs) |
| `0xFC00`-`0xFEFF` | experimental patterns (may change meaning between releases; flagged by consumers) |
| `0xFF00`-`0xFFFE` | system: aliases, tombstone markers and sentinel values |
| `0xFFFF` | invalid / no pattern |

## 4. Allocation rules

1. **Ids are permanent.** Once assigned an id is never changed and never reused. Correcting the text of an entry keeps its id.
2. **Retirement.** An entry that is withdrawn keeps its id as a tombstone (the registry row stays, `kind` = `Retired`); the id is not reassigned.
3. **New patterns** take the next free id in the block range of their domain (`first_pid` upward). Ids inside a domain are therefore ordered by arrival, not by topic.
4. **Overflow.** When a domain is full, new patterns of that domain take the next free id in the reserved range `0xF000`-`0xF7FF` (ids are never moved: published ids stay valid). The logical domain of an overflow id is the `domain` column of the registry (`derivatives.csv`); consumers that decode the domain from `pid >> 8` must treat `0xF0`-`0xF7` as 'look up in the registry'. Alternatively a later bank (`bank + 1`) may re-lay-out the blocks.
5. **Aliases.** A second name for an existing pattern gets no new id; it is recorded as a row in the registry pointing at the canonical id (system range `0xFF00`+ is for alias markers when a distinct id is needed).
6. **Domain of a pattern** is the domain of its primary subject. Cross-domain patterns are stored once and cross-referenced from the other chapters.
7. **Bank changes.** A new bank is created only by adding a new registry file with the same schema; ids in bank 0 are not touched.

## 5. Registry schema (`derivatives.csv`)

| Column | Meaning |
|:---|:---|
| `pid_hex` | 16-bit pattern id, e.g. `0x1A2B` |
| `pid` | the same id as an integer 0-65535 |
| `word32_hex` | the 4-byte channel word with bank 0, e.g. `0x00001A2B` |
| `domain` | domain code from section 2 |
| `ordinal` | position of the entry in the catalog (the leaf ordinal of the Gradient Tree) |
| `part_no`, `part`, `chapter_no`, `chapter`, `group_no`, `group` | where the entry is in `derivatives.md` |
| `kind` | `Rule` or `Row` |
| `expression`, `derivative` | the entry text (pipes unescaped) |
| `key32` | 32-bit FNV-1a of the whitespace-free expression (same key as in the Gradient Tree) |
| `source_line` | line of the entry in `derivatives.md` |

## 6. Adding patterns (procedure)

1. Write the new entries in the catalog format under a part whose first line carries the domain tag, `==================== [DOMAIN] Title ====================` (for example `[NT]`).
2. Run the catalog build: it assigns each new entry the next free id of its domain, rewrites `derivatives.md` (with the `ID` column), `derivatives.csv`, `derivatives-domains.csv` and this file, and fails if a domain is full.
3. Never edit the `ID` column by hand.

## 7. Generated Vetra columns of `derivatives-unified.csv` (columns 41-44)

`derivatives-unified.csv` has four columns after the 40 registry columns (the 40 are unchanged). They are generated by `vetra/platform/vdk/tools/derivative_segments` (awk and sh; see its README for the full rules).

| Column | Name | Meaning |
|:---|:---|:---|
| 41 | `vetra_segments` | `[form, ...]`: up to 10 equivalent Vetra code segments of the row's `expression` (library call, inline, operator form, temporaries, `$fn` plus call, approximation, lookup table, elementwise, stable variants); each form is one line with `;` between statements. Prose rows get the catalog-bound form `pat_p<hex>`. |
| 42 | `vetra_derivative_segment` | the derivative as one Vetra line starting with a tag: `#exact` (the row's `derivative` translated and checked against a central difference), `#approx` (Taylor polynomial), `#lookup` (33-knot table), `#numeric` (central difference `dy <- (f(x + h) - f(x - h)) / (2 * h)` with `h = cbrt(eps) * max(|x|, 1)` = `6.0554544523933395e-6 * max(|x|, 1)`, max written with `fabs` only for `float64`). Every row has a tag and a segment. |
| 43 | `vbf_hex_segments` | `[hex, ...]` aligned with column 41: VBF module hex of each form, `none` where the form was not converted. |
| 44 | `vbf_hex_derivative` | VBF module hex of column 42, or `none`. |

Counts of the committed file: 48,961 rows; `#exact` 756, `#approx` 61, `#lookup` 1,456, `#numeric` 46,688 (about 93 percent of the rows are prose statements without a formula). Re-run `derivative_segments.sh` after `tools/derivatives_unify.py` (which rebuilds only the 40 original columns).

Hex columns: filled by `fill_hex_cache.sh` from the front end converter (VBF module of each form as a function of `float64` variables); a form the front end refuses keeps `none`. State of the committed file: 3,658 of 105,448 forms and 385 of 48,961 derivative segments converted; the refusal reasons and the unknown library calls are listed in the tool README and shrink when the front end grows.

### 7.1 Pack-form rule rows (add-only, 2026-11-21)

Seven rule rows (pids `0x0000` constant, `0x0001` additive, `0x0002` subtractive, `0x0003` multiplicative, `0x0007` chain, `0x000e` linearity, `0x00b6` chain of `f(u)`) carry one more form in column 41 and a pack derivative in column 42 (`#exact`), written with `superposition_rule`, `multivariate_product_rule` and `chain_rule` of `docs/conventions/struct,classes-and-functions.md` Section 30.7 (compile-time packs, call syntax with one brace group per pack parameter). Derivative forms: superposition = the same call over the derivative callables; product = the sum over i of the product with the i-th factor replaced by its derivative; chain = the product of the derivatives, each at the value of the chain below it (`multivariate_product_rule({dg, df}, {{x}, {chain_rule({g}, {{x}}, {{}})}}, {{}, {}})`). The `#exact` check evaluates the tree the pack call denotes on the sample callables of the generator. Rules of the generator: tool README, sections "Pack forms of the rule rows" and "Precedence of the unary minus" (`-x**2` is `(-x)**2` in Vetra; the printer parenthesises a negated power). Counts after the refill: 48,961 rows; `#exact` 762, `#approx` 61, `#lookup` 1,456, `#numeric` 46,682; 105,460 forms of which 59,182 have a hex module; 3,290 derivative modules; file size 77.3 MB.
