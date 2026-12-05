# Coverage of the std ledger

Written by `vetra/platform/vdk/tools/std_ledger/status_report.sh` from the status column of the ledger files (`status_fill.sh`). Percent = (built + subset) / (rows - out_of_scope). A row is `built` only with an export of `vetra/std` under a candidate name and a test in `vetra/tests/stdlib` that mentions the name; `subset` = exported without a test (or a documented subset, or mapped only through a documentation table); `stub` = registered stub; `blocked` = the module checklist (GAPS.md) names it as not built; `out_of_scope` = by design (reason in the notes: `vstat=rule-oos:<reason>`); `unmapped` = no evidence yet. Name matching is exact on candidate names (README, section "Status tool"), so the percentages are lower bounds of what exists under other names.

Note: these counts were computed against the former `vetra/std` and `vetra/tests/stdlib` (branch `dev`); they are not a measurement of the library now in `vetra/vdk/vre/vlib/_base` and `vetra/vdk/vre/vlib/stdlib`. Module names starting with `_base/` or `stdlib/` are folders of the new library (README, section "Library location"); the others are former paths without a verified counterpart. The generating tools exist on branch `dev` only.

## Per language

| Language | Scope | Rows | Built | Subset | Stub | Blocked | Out of scope | Unmapped | Built+subset % of in scope |
| :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| all | all | 368884 | 1067 | 1762 | 44 | 209 | 67131 | 298671 | 0.94 |
| c | libraries | 5 | 0 | 0 | 0 | 0 | 0 | 5 | 0.00 |
| c | std | 14950 | 187 | 122 | 0 | 61 | 63 | 14517 | 2.08 |
| cpp | libraries | 138 | 0 | 0 | 0 | 0 | 0 | 138 | 0.00 |
| cpp | std | 10339 | 203 | 8 | 0 | 71 | 7 | 10050 | 2.04 |
| fortran | libraries | 53 | 0 | 0 | 0 | 0 | 0 | 53 | 0.00 |
| fortran | std | 451 | 0 | 0 | 0 | 0 | 0 | 451 | 0.00 |
| go | libraries | 57993 | 9 | 10 | 0 | 2 | 0 | 57972 | 0.03 |
| go | std | 16245 | 101 | 344 | 0 | 1 | 4467 | 11332 | 3.78 |
| java | libraries | 78 | 0 | 0 | 0 | 0 | 0 | 78 | 0.00 |
| java | std | 53993 | 26 | 19 | 1 | 0 | 28164 | 25783 | 0.17 |
| javascript | libraries | 84 | 0 | 0 | 0 | 0 | 0 | 84 | 0.00 |
| javascript | std | 6043 | 10 | 154 | 0 | 6 | 220 | 5653 | 2.82 |
| python | libraries | 39446 | 35 | 19 | 7 | 1 | 0 | 39384 | 0.14 |
| python | std | 20667 | 336 | 904 | 34 | 53 | 2256 | 17084 | 6.74 |
| rust | libraries | 96592 | 98 | 101 | 2 | 9 | 169 | 96213 | 0.21 |
| rust | std | 50487 | 58 | 81 | 0 | 5 | 31501 | 18842 | 0.73 |
| topic | topics | 458 | 0 | 0 | 0 | 0 | 0 | 458 | 0.00 |
| typescript | libraries | 85 | 0 | 0 | 0 | 0 | 0 | 85 | 0.00 |
| typescript | std | 777 | 4 | 0 | 0 | 0 | 284 | 489 | 0.81 |

## Per language and area

| Language | Scope | Area | Rows | Built | Subset | Stub | Blocked | Out of scope | Unmapped | Built+subset % of in scope |
| :--- | :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| c | libraries | db | 2 | 0 | 0 | 0 | 0 | 0 | 2 | 0.00 |
| c | libraries | math | 2 | 0 | 0 | 0 | 0 | 0 | 2 | 0.00 |
| c | libraries | types | 1 | 0 | 0 | 0 | 0 | 0 | 1 | 0.00 |
| c | std | algorithms | 19 | 3 | 0 | 0 | 0 | 0 | 16 | 15.79 |
| c | std | async | 372 | 0 | 38 | 0 | 0 | 0 | 334 | 10.22 |
| c | std | build | 192 | 0 | 0 | 0 | 0 | 0 | 192 | 0.00 |
| c | std | cli | 95 | 0 | 0 | 0 | 0 | 0 | 95 | 0.00 |
| c | std | containers | 18 | 0 | 0 | 0 | 0 | 0 | 18 | 0.00 |
| c | std | encoding | 14 | 0 | 0 | 0 | 6 | 0 | 8 | 0.00 |
| c | std | errors | 237 | 23 | 2 | 0 | 0 | 0 | 212 | 10.55 |
| c | std | ffi | 3692 | 17 | 0 | 0 | 3 | 63 | 3609 | 0.47 |
| c | std | files | 1132 | 1 | 1 | 0 | 0 | 0 | 1130 | 0.18 |
| c | std | formatting | 29 | 4 | 0 | 0 | 11 | 0 | 14 | 13.79 |
| c | std | io | 186 | 18 | 16 | 0 | 21 | 0 | 131 | 18.28 |
| c | std | locale | 228 | 1 | 0 | 0 | 0 | 0 | 227 | 0.44 |
| c | std | logging | 98 | 4 | 8 | 0 | 0 | 0 | 86 | 12.24 |
| c | std | math | 1592 | 0 | 0 | 0 | 0 | 0 | 1592 | 0.00 |
| c | std | memory | 359 | 9 | 0 | 0 | 7 | 0 | 343 | 2.51 |
| c | std | ml | 80 | 0 | 0 | 0 | 0 | 0 | 80 | 0.00 |
| c | std | net | 2533 | 0 | 0 | 0 | 0 | 0 | 2533 | 0.00 |
| c | std | numbers | 367 | 14 | 2 | 0 | 3 | 0 | 348 | 4.36 |
| c | std | os | 767 | 3 | 0 | 0 | 0 | 0 | 764 | 0.39 |
| c | std | other | 71 | 2 | 0 | 0 | 0 | 0 | 69 | 2.82 |
| c | std | processes | 713 | 17 | 6 | 0 | 0 | 0 | 690 | 3.23 |
| c | std | random | 28 | 0 | 1 | 0 | 0 | 0 | 27 | 3.57 |
| c | std | regex | 98 | 0 | 0 | 0 | 0 | 0 | 98 | 0.00 |
| c | std | signals | 466 | 5 | 3 | 0 | 0 | 0 | 458 | 1.72 |
| c | std | strings | 71 | 19 | 0 | 0 | 0 | 0 | 52 | 26.76 |
| c | std | sync | 95 | 0 | 0 | 0 | 0 | 0 | 95 | 0.00 |
| c | std | terminal | 269 | 8 | 38 | 0 | 0 | 0 | 223 | 17.10 |
| c | std | text | 62 | 26 | 4 | 0 | 0 | 0 | 32 | 48.39 |
| c | std | threads | 375 | 0 | 0 | 0 | 0 | 0 | 375 | 0.00 |
| c | std | time | 180 | 5 | 2 | 0 | 7 | 0 | 166 | 3.89 |
| c | std | types | 356 | 0 | 1 | 0 | 0 | 0 | 355 | 0.28 |
| c | std | unicode | 156 | 8 | 0 | 0 | 3 | 0 | 145 | 5.13 |
| cpp | libraries | async | 1 | 0 | 0 | 0 | 0 | 0 | 1 | 0.00 |
| cpp | libraries | compression | 14 | 0 | 0 | 0 | 0 | 0 | 14 | 0.00 |
| cpp | libraries | crypto | 7 | 0 | 0 | 0 | 0 | 0 | 7 | 0.00 |
| cpp | libraries | db | 42 | 0 | 0 | 0 | 0 | 0 | 42 | 0.00 |
| cpp | libraries | files | 1 | 0 | 0 | 0 | 0 | 0 | 1 | 0.00 |
| cpp | libraries | graphics | 9 | 0 | 0 | 0 | 0 | 0 | 9 | 0.00 |
| cpp | libraries | http | 2 | 0 | 0 | 0 | 0 | 0 | 2 | 0.00 |
| cpp | libraries | image | 5 | 0 | 0 | 0 | 0 | 0 | 5 | 0.00 |
| cpp | libraries | logging | 1 | 0 | 0 | 0 | 0 | 0 | 1 | 0.00 |
| cpp | libraries | math | 17 | 0 | 0 | 0 | 0 | 0 | 17 | 0.00 |
| cpp | libraries | ml | 6 | 0 | 0 | 0 | 0 | 0 | 6 | 0.00 |
| cpp | libraries | net | 6 | 0 | 0 | 0 | 0 | 0 | 6 | 0.00 |
| cpp | libraries | other | 6 | 0 | 0 | 0 | 0 | 0 | 6 | 0.00 |
| cpp | libraries | serialization | 8 | 0 | 0 | 0 | 0 | 0 | 8 | 0.00 |
| cpp | libraries | testing | 4 | 0 | 0 | 0 | 0 | 0 | 4 | 0.00 |
| cpp | libraries | types | 9 | 0 | 0 | 0 | 0 | 0 | 9 | 0.00 |
| cpp | std | algorithms | 1431 | 1 | 0 | 0 | 8 | 0 | 1422 | 0.07 |
| cpp | std | build | 289 | 0 | 0 | 0 | 0 | 0 | 289 | 0.00 |
| cpp | std | containers | 1678 | 11 | 1 | 0 | 2 | 0 | 1664 | 0.72 |
| cpp | std | errors | 230 | 8 | 0 | 0 | 1 | 4 | 217 | 3.54 |
| cpp | std | formatting | 63 | 0 | 0 | 0 | 0 | 0 | 63 | 0.00 |
| cpp | std | functional | 142 | 0 | 0 | 0 | 0 | 0 | 142 | 0.00 |
| cpp | std | iterators | 207 | 0 | 0 | 0 | 0 | 0 | 207 | 0.00 |
| cpp | std | locale | 210 | 1 | 0 | 0 | 1 | 0 | 208 | 0.48 |
| cpp | std | math | 1495 | 20 | 0 | 0 | 0 | 0 | 1475 | 1.34 |
| cpp | std | memory | 404 | 55 | 1 | 0 | 7 | 0 | 341 | 13.86 |
| cpp | std | os | 13 | 8 | 0 | 0 | 0 | 0 | 5 | 61.54 |
| cpp | std | other | 24 | 0 | 0 | 0 | 0 | 0 | 24 | 0.00 |
| cpp | std | regex | 231 | 0 | 0 | 0 | 0 | 0 | 231 | 0.00 |
| cpp | std | streams | 1535 | 23 | 4 | 0 | 31 | 0 | 1477 | 1.76 |
| cpp | std | strings | 881 | 73 | 2 | 0 | 16 | 0 | 790 | 8.51 |
| cpp | std | threads | 522 | 1 | 0 | 0 | 0 | 0 | 521 | 0.19 |
| cpp | std | time | 516 | 2 | 0 | 0 | 5 | 0 | 509 | 0.39 |
| cpp | std | types | 468 | 0 | 0 | 0 | 0 | 3 | 465 | 0.00 |
| fortran | libraries | crypto | 2 | 0 | 0 | 0 | 0 | 0 | 2 | 0.00 |
| fortran | libraries | db | 10 | 0 | 0 | 0 | 0 | 0 | 10 | 0.00 |
| fortran | libraries | math | 23 | 0 | 0 | 0 | 0 | 0 | 23 | 0.00 |
| fortran | libraries | ml | 4 | 0 | 0 | 0 | 0 | 0 | 4 | 0.00 |
| fortran | libraries | other | 3 | 0 | 0 | 0 | 0 | 0 | 3 | 0.00 |
| fortran | libraries | serialization | 4 | 0 | 0 | 0 | 0 | 0 | 4 | 0.00 |
| fortran | libraries | testing | 2 | 0 | 0 | 0 | 0 | 0 | 2 | 0.00 |
| fortran | libraries | types | 5 | 0 | 0 | 0 | 0 | 0 | 5 | 0.00 |
| fortran | std | containers | 53 | 0 | 0 | 0 | 0 | 0 | 53 | 0.00 |
| fortran | std | ffi | 50 | 0 | 0 | 0 | 0 | 0 | 50 | 0.00 |
| fortran | std | io | 2 | 0 | 0 | 0 | 0 | 0 | 2 | 0.00 |
| fortran | std | math | 102 | 0 | 0 | 0 | 0 | 0 | 102 | 0.00 |
| fortran | std | numbers | 176 | 0 | 0 | 0 | 0 | 0 | 176 | 0.00 |
| fortran | std | os | 5 | 0 | 0 | 0 | 0 | 0 | 5 | 0.00 |
| fortran | std | random | 3 | 0 | 0 | 0 | 0 | 0 | 3 | 0.00 |
| fortran | std | strings | 20 | 0 | 0 | 0 | 0 | 0 | 20 | 0.00 |
| fortran | std | time | 3 | 0 | 0 | 0 | 0 | 0 | 3 | 0.00 |
| fortran | std | types | 37 | 0 | 0 | 0 | 0 | 0 | 37 | 0.00 |
| go | libraries | cli | 721 | 1 | 1 | 0 | 0 | 0 | 719 | 0.28 |
| go | libraries | crypto | 1425 | 6 | 0 | 0 | 0 | 0 | 1419 | 0.42 |
| go | libraries | db | 42807 | 0 | 2 | 0 | 2 | 0 | 42803 | 0.00 |
| go | libraries | logging | 880 | 0 | 1 | 0 | 0 | 0 | 879 | 0.11 |
| go | libraries | net | 6982 | 1 | 1 | 0 | 0 | 0 | 6980 | 0.03 |
| go | libraries | other | 1942 | 0 | 0 | 0 | 0 | 0 | 1942 | 0.00 |
| go | libraries | serialization | 2363 | 0 | 0 | 0 | 0 | 0 | 2363 | 0.00 |
| go | libraries | terminal | 2 | 0 | 0 | 0 | 0 | 0 | 2 | 0.00 |
| go | libraries | testing | 843 | 0 | 5 | 0 | 0 | 0 | 838 | 0.59 |
| go | libraries | types | 28 | 1 | 0 | 0 | 0 | 0 | 27 | 3.57 |
| go | std | cli | 195 | 2 | 0 | 0 | 0 | 0 | 193 | 1.03 |
| go | std | compression | 216 | 0 | 0 | 0 | 0 | 0 | 216 | 0.00 |
| go | std | containers | 135 | 3 | 0 | 0 | 1 | 0 | 131 | 2.22 |
| go | std | crypto | 946 | 4 | 2 | 0 | 0 | 0 | 940 | 0.63 |
| go | std | encoding | 80 | 0 | 2 | 0 | 0 | 0 | 78 | 2.50 |
| go | std | errors | 8 | 0 | 0 | 0 | 0 | 0 | 8 | 0.00 |
| go | std | files | 141 | 2 | 2 | 0 | 0 | 0 | 137 | 2.84 |
| go | std | formatting | 44 | 1 | 0 | 0 | 0 | 0 | 43 | 2.27 |
| go | std | hashing | 132 | 0 | 0 | 0 | 0 | 0 | 132 | 0.00 |
| go | std | http | 550 | 0 | 0 | 0 | 0 | 0 | 550 | 0.00 |
| go | std | image | 414 | 0 | 0 | 0 | 0 | 0 | 414 | 0.00 |
| go | std | io | 162 | 1 | 6 | 0 | 0 | 0 | 155 | 4.32 |
| go | std | logging | 243 | 2 | 30 | 0 | 0 | 0 | 211 | 13.17 |
| go | std | math | 293 | 4 | 0 | 0 | 0 | 0 | 289 | 1.37 |
| go | std | net | 667 | 0 | 4 | 0 | 0 | 0 | 663 | 0.60 |
| go | std | numbers | 95 | 0 | 0 | 0 | 0 | 0 | 95 | 0.00 |
| go | std | os | 5182 | 59 | 283 | 0 | 0 | 7 | 4833 | 6.61 |
| go | std | processes | 40 | 0 | 0 | 0 | 0 | 0 | 40 | 0.00 |
| go | std | random | 104 | 0 | 1 | 0 | 0 | 0 | 103 | 0.96 |
| go | std | reflection | 4457 | 1 | 8 | 0 | 0 | 4448 | 0 | 100.00 |
| go | std | regex | 164 | 0 | 0 | 0 | 0 | 0 | 164 | 0.00 |
| go | std | serialization | 297 | 2 | 0 | 0 | 0 | 0 | 295 | 0.67 |
| go | std | signals | 7 | 0 | 0 | 0 | 0 | 0 | 7 | 0.00 |
| go | std | sql | 256 | 0 | 0 | 0 | 0 | 0 | 256 | 0.00 |
| go | std | sync | 164 | 0 | 0 | 0 | 0 | 0 | 164 | 0.00 |
| go | std | testing | 198 | 0 | 1 | 0 | 0 | 0 | 197 | 0.51 |
| go | std | text | 806 | 0 | 5 | 0 | 0 | 0 | 801 | 0.62 |
| go | std | time | 147 | 20 | 0 | 0 | 0 | 0 | 127 | 13.61 |
| go | std | types | 82 | 0 | 0 | 0 | 0 | 12 | 70 | 0.00 |
| go | std | unicode | 20 | 0 | 0 | 0 | 0 | 0 | 20 | 0.00 |
| java | libraries | audio | 3 | 0 | 0 | 0 | 0 | 0 | 3 | 0.00 |
| java | libraries | cli | 1 | 0 | 0 | 0 | 0 | 0 | 1 | 0.00 |
| java | libraries | crypto | 2 | 0 | 0 | 0 | 0 | 0 | 2 | 0.00 |
| java | libraries | db | 20 | 0 | 0 | 0 | 0 | 0 | 20 | 0.00 |
| java | libraries | http | 1 | 0 | 0 | 0 | 0 | 0 | 1 | 0.00 |
| java | libraries | logging | 7 | 0 | 0 | 0 | 0 | 0 | 7 | 0.00 |
| java | libraries | net | 11 | 0 | 0 | 0 | 0 | 0 | 11 | 0.00 |
| java | libraries | other | 17 | 0 | 0 | 0 | 0 | 0 | 17 | 0.00 |
| java | libraries | serialization | 7 | 0 | 0 | 0 | 0 | 0 | 7 | 0.00 |
| java | libraries | testing | 5 | 0 | 0 | 0 | 0 | 0 | 5 | 0.00 |
| java | libraries | types | 4 | 0 | 0 | 0 | 0 | 0 | 4 | 0.00 |
| java | std | audio | 651 | 0 | 0 | 0 | 0 | 352 | 299 | 0.00 |
| java | std | build | 925 | 0 | 0 | 0 | 0 | 925 | 0 | 0.00 |
| java | std | compression | 362 | 0 | 0 | 0 | 0 | 0 | 362 | 0.00 |
| java | std | containers | 1812 | 5 | 1 | 0 | 0 | 150 | 1656 | 0.36 |
| java | std | crypto | 3035 | 3 | 2 | 1 | 0 | 6 | 3023 | 0.17 |
| java | std | db | 28 | 0 | 0 | 0 | 0 | 0 | 28 | 0.00 |
| java | std | encoding | 163 | 0 | 0 | 0 | 0 | 4 | 159 | 0.00 |
| java | std | errors | 1802 | 0 | 0 | 0 | 0 | 217 | 1585 | 0.00 |
| java | std | files | 423 | 0 | 0 | 0 | 0 | 35 | 388 | 0.00 |
| java | std | formatting | 209 | 0 | 0 | 0 | 0 | 6 | 203 | 0.00 |
| java | std | functional | 544 | 1 | 0 | 0 | 0 | 0 | 543 | 0.18 |
| java | std | graphics | 20995 | 2 | 1 | 0 | 0 | 20992 | 0 | 100.00 |
| java | std | http | 183 | 0 | 0 | 0 | 0 | 0 | 183 | 0.00 |
| java | std | image | 2465 | 0 | 0 | 0 | 0 | 1142 | 1323 | 0.00 |
| java | std | io | 1870 | 0 | 2 | 0 | 0 | 156 | 1712 | 0.12 |
| java | std | locale | 562 | 0 | 0 | 0 | 0 | 42 | 520 | 0.00 |
| java | std | logging | 219 | 2 | 3 | 0 | 0 | 0 | 214 | 2.28 |
| java | std | memory | 29 | 0 | 0 | 0 | 0 | 0 | 29 | 0.00 |
| java | std | net | 1598 | 2 | 2 | 0 | 0 | 251 | 1343 | 0.30 |
| java | std | numbers | 761 | 0 | 0 | 0 | 0 | 0 | 761 | 0.00 |
| java | std | os | 2152 | 0 | 4 | 0 | 0 | 160 | 1988 | 0.20 |
| java | std | other | 96 | 0 | 0 | 0 | 0 | 36 | 60 | 0.00 |
| java | std | processes | 133 | 0 | 0 | 0 | 0 | 0 | 133 | 0.00 |
| java | std | random | 176 | 0 | 0 | 0 | 0 | 0 | 176 | 0.00 |
| java | std | reflection | 3609 | 0 | 1 | 0 | 0 | 3608 | 0 | 100.00 |
| java | std | regex | 19 | 0 | 0 | 0 | 0 | 0 | 19 | 0.00 |
| java | std | serialization | 1727 | 1 | 0 | 0 | 0 | 0 | 1726 | 0.06 |
| java | std | sql | 1837 | 1 | 0 | 0 | 0 | 55 | 1781 | 0.06 |
| java | std | strings | 429 | 0 | 0 | 0 | 0 | 0 | 429 | 0.00 |
| java | std | sync | 552 | 0 | 0 | 0 | 0 | 0 | 552 | 0.00 |
| java | std | threads | 1552 | 0 | 0 | 0 | 0 | 0 | 1552 | 0.00 |
| java | std | time | 2246 | 9 | 0 | 0 | 0 | 24 | 2213 | 0.41 |
| java | std | types | 41 | 0 | 3 | 0 | 0 | 0 | 38 | 7.32 |
| java | std | unicode | 788 | 0 | 0 | 0 | 0 | 3 | 785 | 0.00 |
| javascript | libraries | cli | 4 | 0 | 0 | 0 | 0 | 0 | 4 | 0.00 |
| javascript | libraries | db | 15 | 0 | 0 | 0 | 0 | 0 | 15 | 0.00 |
| javascript | libraries | graphics | 12 | 0 | 0 | 0 | 0 | 0 | 12 | 0.00 |
| javascript | libraries | http | 3 | 0 | 0 | 0 | 0 | 0 | 3 | 0.00 |
| javascript | libraries | logging | 2 | 0 | 0 | 0 | 0 | 0 | 2 | 0.00 |
| javascript | libraries | ml | 1 | 0 | 0 | 0 | 0 | 0 | 1 | 0.00 |
| javascript | libraries | net | 15 | 0 | 0 | 0 | 0 | 0 | 15 | 0.00 |
| javascript | libraries | other | 2 | 0 | 0 | 0 | 0 | 0 | 2 | 0.00 |
| javascript | libraries | terminal | 2 | 0 | 0 | 0 | 0 | 0 | 2 | 0.00 |
| javascript | libraries | testing | 5 | 0 | 0 | 0 | 0 | 0 | 5 | 0.00 |
| javascript | libraries | types | 23 | 0 | 0 | 0 | 0 | 0 | 23 | 0.00 |
| javascript | std | async | 356 | 0 | 0 | 0 | 0 | 1 | 355 | 0.00 |
| javascript | std | compression | 343 | 0 | 0 | 0 | 0 | 0 | 343 | 0.00 |
| javascript | std | containers | 116 | 0 | 0 | 0 | 0 | 0 | 116 | 0.00 |
| javascript | std | crypto | 247 | 0 | 0 | 0 | 0 | 0 | 247 | 0.00 |
| javascript | std | db | 81 | 0 | 0 | 0 | 0 | 0 | 81 | 0.00 |
| javascript | std | encoding | 83 | 0 | 0 | 0 | 0 | 0 | 83 | 0.00 |
| javascript | std | errors | 79 | 1 | 0 | 0 | 0 | 0 | 78 | 1.27 |
| javascript | std | files | 418 | 7 | 12 | 0 | 6 | 0 | 393 | 4.55 |
| javascript | std | functional | 152 | 0 | 0 | 0 | 0 | 0 | 152 | 0.00 |
| javascript | std | http | 658 | 0 | 0 | 0 | 0 | 0 | 658 | 0.00 |
| javascript | std | logging | 132 | 0 | 0 | 0 | 0 | 0 | 132 | 0.00 |
| javascript | std | math | 77 | 0 | 0 | 0 | 0 | 0 | 77 | 0.00 |
| javascript | std | memory | 382 | 0 | 0 | 0 | 0 | 0 | 382 | 0.00 |
| javascript | std | net | 306 | 0 | 0 | 0 | 0 | 0 | 306 | 0.00 |
| javascript | std | numbers | 7 | 0 | 0 | 0 | 0 | 0 | 7 | 0.00 |
| javascript | std | os | 1354 | 0 | 128 | 0 | 0 | 68 | 1158 | 9.95 |
| javascript | std | other | 45 | 0 | 0 | 0 | 0 | 45 | 0 | 0.00 |
| javascript | std | processes | 14 | 0 | 0 | 0 | 0 | 0 | 14 | 0.00 |
| javascript | std | reflection | 106 | 0 | 0 | 0 | 0 | 106 | 0 | 0.00 |
| javascript | std | serialization | 7 | 1 | 0 | 0 | 0 | 0 | 6 | 14.29 |
| javascript | std | streams | 428 | 0 | 0 | 0 | 0 | 0 | 428 | 0.00 |
| javascript | std | terminal | 53 | 0 | 0 | 0 | 0 | 0 | 53 | 0.00 |
| javascript | std | testing | 253 | 0 | 14 | 0 | 0 | 0 | 239 | 5.53 |
| javascript | std | text | 127 | 0 | 0 | 0 | 0 | 0 | 127 | 0.00 |
| javascript | std | time | 219 | 1 | 0 | 0 | 0 | 0 | 218 | 0.46 |
| python | libraries | async | 1 | 0 | 0 | 0 | 0 | 0 | 1 | 0.00 |
| python | libraries | audio | 8 | 0 | 0 | 0 | 0 | 0 | 8 | 0.00 |
| python | libraries | cli | 870 | 0 | 0 | 0 | 0 | 0 | 870 | 0.00 |
| python | libraries | compression | 5 | 0 | 0 | 0 | 0 | 0 | 5 | 0.00 |
| python | libraries | crypto | 4170 | 12 | 1 | 0 | 0 | 0 | 4157 | 0.31 |
| python | libraries | db | 15163 | 3 | 6 | 0 | 0 | 0 | 15154 | 0.06 |
| python | libraries | encoding | 78 | 0 | 0 | 0 | 0 | 0 | 78 | 0.00 |
| python | libraries | files | 6 | 0 | 0 | 0 | 0 | 0 | 6 | 0.00 |
| python | libraries | graphics | 14 | 0 | 0 | 0 | 0 | 0 | 14 | 0.00 |
| python | libraries | http | 1592 | 0 | 0 | 1 | 0 | 0 | 1591 | 0.00 |
| python | libraries | image | 12 | 0 | 0 | 0 | 0 | 0 | 12 | 0.00 |
| python | libraries | logging | 2 | 0 | 0 | 0 | 0 | 0 | 2 | 0.00 |
| python | libraries | math | 107 | 0 | 0 | 0 | 0 | 0 | 107 | 0.00 |
| python | libraries | ml | 147 | 0 | 0 | 0 | 0 | 0 | 147 | 0.00 |
| python | libraries | net | 4356 | 6 | 0 | 0 | 0 | 0 | 4350 | 0.14 |
| python | libraries | other | 39 | 0 | 0 | 0 | 0 | 0 | 39 | 0.00 |
| python | libraries | serialization | 4547 | 4 | 5 | 0 | 0 | 0 | 4538 | 0.20 |
| python | libraries | terminal | 5002 | 4 | 1 | 6 | 0 | 0 | 4991 | 0.10 |
| python | libraries | testing | 21 | 0 | 0 | 0 | 0 | 0 | 21 | 0.00 |
| python | libraries | types | 3306 | 6 | 6 | 0 | 1 | 0 | 3293 | 0.36 |
| python | std | async | 982 | 7 | 0 | 1 | 2 | 0 | 972 | 0.71 |
| python | std | audio | 46 | 0 | 0 | 0 | 0 | 0 | 46 | 0.00 |
| python | std | build | 523 | 7 | 1 | 1 | 5 | 509 | 0 | 57.14 |
| python | std | cli | 168 | 4 | 19 | 0 | 0 | 0 | 145 | 13.69 |
| python | std | compression | 622 | 1 | 0 | 0 | 3 | 21 | 597 | 0.17 |
| python | std | containers | 293 | 5 | 8 | 0 | 4 | 2 | 274 | 4.47 |
| python | std | db | 533 | 2 | 0 | 0 | 0 | 0 | 531 | 0.38 |
| python | std | encoding | 1897 | 0 | 8 | 1 | 0 | 0 | 1888 | 0.42 |
| python | std | errors | 96 | 7 | 1 | 0 | 0 | 1 | 87 | 8.42 |
| python | std | ffi | 350 | 3 | 5 | 0 | 0 | 0 | 342 | 2.29 |
| python | std | files | 1590 | 36 | 225 | 0 | 4 | 2 | 1323 | 16.44 |
| python | std | functional | 135 | 0 | 0 | 1 | 0 | 0 | 134 | 0.00 |
| python | std | hashing | 59 | 3 | 2 | 0 | 0 | 0 | 54 | 8.47 |
| python | std | http | 934 | 4 | 49 | 0 | 2 | 1 | 878 | 5.68 |
| python | std | image | 10 | 0 | 2 | 0 | 0 | 0 | 8 | 20.00 |
| python | std | io | 178 | 4 | 2 | 0 | 0 | 0 | 172 | 3.37 |
| python | std | iterators | 37 | 0 | 10 | 0 | 0 | 0 | 27 | 27.03 |
| python | std | locale | 125 | 12 | 0 | 1 | 0 | 0 | 112 | 9.60 |
| python | std | logging | 359 | 10 | 28 | 4 | 5 | 0 | 312 | 10.58 |
| python | std | math | 439 | 0 | 5 | 3 | 0 | 0 | 431 | 1.14 |
| python | std | memory | 200 | 5 | 19 | 0 | 2 | 0 | 174 | 12.00 |
| python | std | net | 2386 | 22 | 100 | 6 | 2 | 0 | 2256 | 5.11 |
| python | std | numbers | 36 | 0 | 9 | 0 | 0 | 0 | 27 | 25.00 |
| python | std | os | 1164 | 130 | 223 | 1 | 0 | 0 | 810 | 30.33 |
| python | std | other | 1 | 0 | 0 | 0 | 0 | 1 | 0 | 0.00 |
| python | std | processes | 26 | 0 | 0 | 0 | 0 | 0 | 26 | 0.00 |
| python | std | random | 79 | 0 | 0 | 0 | 0 | 0 | 79 | 0.00 |
| python | std | reflection | 1505 | 8 | 81 | 4 | 14 | 1398 | 0 | 83.18 |
| python | std | regex | 414 | 1 | 11 | 0 | 9 | 0 | 393 | 2.90 |
| python | std | serialization | 1694 | 10 | 71 | 0 | 0 | 0 | 1613 | 4.78 |
| python | std | signals | 121 | 2 | 1 | 0 | 0 | 0 | 118 | 2.48 |
| python | std | terminal | 780 | 0 | 1 | 0 | 0 | 318 | 461 | 0.22 |
| python | std | testing | 680 | 2 | 4 | 2 | 1 | 0 | 671 | 0.88 |
| python | std | text | 387 | 13 | 15 | 1 | 0 | 0 | 358 | 7.24 |
| python | std | threads | 932 | 2 | 3 | 4 | 0 | 0 | 923 | 0.54 |
| python | std | time | 318 | 26 | 0 | 0 | 0 | 0 | 292 | 8.18 |
| python | std | types | 537 | 10 | 1 | 0 | 0 | 3 | 523 | 2.06 |
| python | std | unicode | 31 | 0 | 0 | 4 | 0 | 0 | 27 | 0.00 |
| rust | libraries | async | 2148 | 28 | 14 | 0 | 0 | 0 | 2106 | 1.96 |
| rust | libraries | cli | 25 | 0 | 0 | 0 | 0 | 0 | 25 | 0.00 |
| rust | libraries | crypto | 2588 | 0 | 26 | 0 | 1 | 0 | 2561 | 1.00 |
| rust | libraries | db | 2637 | 3 | 3 | 0 | 2 | 0 | 2629 | 0.23 |
| rust | libraries | files | 70397 | 50 | 20 | 0 | 0 | 0 | 70327 | 0.10 |
| rust | libraries | http | 1738 | 0 | 0 | 0 | 0 | 0 | 1738 | 0.00 |
| rust | libraries | logging | 744 | 1 | 5 | 0 | 0 | 0 | 738 | 0.81 |
| rust | libraries | net | 2651 | 1 | 1 | 2 | 3 | 0 | 2644 | 0.08 |
| rust | libraries | other | 167 | 0 | 1 | 0 | 0 | 0 | 166 | 0.60 |
| rust | libraries | serialization | 3380 | 0 | 6 | 0 | 0 | 0 | 3374 | 0.18 |
| rust | libraries | terminal | 1660 | 0 | 0 | 0 | 0 | 0 | 1660 | 0.00 |
| rust | libraries | testing | 1391 | 2 | 0 | 0 | 0 | 0 | 1389 | 0.14 |
| rust | libraries | types | 7066 | 13 | 25 | 0 | 3 | 169 | 6856 | 0.55 |
| rust | std | async | 231 | 3 | 0 | 0 | 0 | 0 | 228 | 1.30 |
| rust | std | build | 191 | 0 | 2 | 0 | 0 | 189 | 0 | 100.00 |
| rust | std | containers | 2204 | 2 | 0 | 0 | 0 | 0 | 2202 | 0.09 |
| rust | std | errors | 193 | 6 | 1 | 0 | 0 | 0 | 186 | 3.63 |
| rust | std | ffi | 383 | 0 | 0 | 0 | 0 | 0 | 383 | 0.00 |
| rust | std | files | 268 | 16 | 11 | 0 | 2 | 0 | 239 | 10.07 |
| rust | std | formatting | 451 | 0 | 2 | 0 | 0 | 0 | 449 | 0.44 |
| rust | std | io | 1126 | 0 | 22 | 0 | 1 | 0 | 1103 | 1.95 |
| rust | std | iterators | 435 | 0 | 0 | 0 | 0 | 0 | 435 | 0.00 |
| rust | std | net | 325 | 0 | 0 | 0 | 0 | 0 | 325 | 0.00 |
| rust | std | numbers | 38939 | 0 | 0 | 0 | 0 | 31270 | 7669 | 0.00 |
| rust | std | os | 579 | 5 | 4 | 0 | 0 | 0 | 570 | 1.55 |
| rust | std | other | 62 | 0 | 0 | 0 | 0 | 0 | 62 | 0.00 |
| rust | std | processes | 67 | 6 | 4 | 0 | 0 | 0 | 57 | 14.93 |
| rust | std | text | 1755 | 0 | 0 | 0 | 0 | 0 | 1755 | 0.00 |
| rust | std | threads | 1170 | 5 | 4 | 0 | 0 | 0 | 1161 | 0.77 |
| rust | std | time | 125 | 1 | 1 | 0 | 0 | 0 | 123 | 1.60 |
| rust | std | types | 1983 | 14 | 30 | 0 | 2 | 42 | 1895 | 2.27 |
| topic | topics | cli | 21 | 0 | 0 | 0 | 0 | 0 | 21 | 0.00 |
| topic | topics | math | 2 | 0 | 0 | 0 | 0 | 0 | 2 | 0.00 |
| topic | topics | other | 432 | 0 | 0 | 0 | 0 | 0 | 432 | 0.00 |
| topic | topics | types | 3 | 0 | 0 | 0 | 0 | 0 | 3 | 0.00 |
| typescript | libraries | cli | 4 | 0 | 0 | 0 | 0 | 0 | 4 | 0.00 |
| typescript | libraries | db | 10 | 0 | 0 | 0 | 0 | 0 | 10 | 0.00 |
| typescript | libraries | graphics | 9 | 0 | 0 | 0 | 0 | 0 | 9 | 0.00 |
| typescript | libraries | http | 3 | 0 | 0 | 0 | 0 | 0 | 3 | 0.00 |
| typescript | libraries | logging | 2 | 0 | 0 | 0 | 0 | 0 | 2 | 0.00 |
| typescript | libraries | ml | 1 | 0 | 0 | 0 | 0 | 0 | 1 | 0.00 |
| typescript | libraries | net | 16 | 0 | 0 | 0 | 0 | 0 | 16 | 0.00 |
| typescript | libraries | serialization | 1 | 0 | 0 | 0 | 0 | 0 | 1 | 0.00 |
| typescript | libraries | terminal | 2 | 0 | 0 | 0 | 0 | 0 | 2 | 0.00 |
| typescript | libraries | testing | 6 | 0 | 0 | 0 | 0 | 0 | 6 | 0.00 |
| typescript | libraries | types | 31 | 0 | 0 | 0 | 0 | 0 | 31 | 0.00 |
| typescript | std | async | 95 | 0 | 0 | 0 | 0 | 65 | 30 | 0.00 |
| typescript | std | audio | 9 | 0 | 0 | 0 | 0 | 9 | 0 | 0.00 |
| typescript | std | containers | 68 | 0 | 0 | 0 | 0 | 0 | 68 | 0.00 |
| typescript | std | crypto | 3 | 0 | 0 | 0 | 0 | 3 | 0 | 0.00 |
| typescript | std | db | 11 | 0 | 0 | 0 | 0 | 11 | 0 | 0.00 |
| typescript | std | errors | 26 | 2 | 0 | 0 | 0 | 0 | 24 | 7.69 |
| typescript | std | files | 4 | 0 | 0 | 0 | 0 | 4 | 0 | 0.00 |
| typescript | std | graphics | 79 | 0 | 0 | 0 | 0 | 79 | 0 | 0.00 |
| typescript | std | http | 17 | 0 | 0 | 0 | 0 | 17 | 0 | 0.00 |
| typescript | std | iterators | 38 | 0 | 0 | 0 | 0 | 0 | 38 | 0.00 |
| typescript | std | locale | 59 | 0 | 0 | 0 | 0 | 0 | 59 | 0.00 |
| typescript | std | math | 9 | 0 | 0 | 0 | 0 | 0 | 9 | 0.00 |
| typescript | std | memory | 50 | 0 | 0 | 0 | 0 | 0 | 50 | 0.00 |
| typescript | std | numbers | 9 | 0 | 0 | 0 | 0 | 0 | 9 | 0.00 |
| typescript | std | os | 4 | 0 | 0 | 0 | 0 | 4 | 0 | 0.00 |
| typescript | std | reflection | 87 | 0 | 0 | 0 | 0 | 87 | 0 | 0.00 |
| typescript | std | regex | 8 | 0 | 0 | 0 | 0 | 0 | 8 | 0.00 |
| typescript | std | serialization | 1 | 0 | 0 | 0 | 0 | 0 | 1 | 0.00 |
| typescript | std | streams | 5 | 0 | 0 | 0 | 0 | 5 | 0 | 0.00 |
| typescript | std | text | 20 | 0 | 0 | 0 | 0 | 0 | 20 | 0.00 |
| typescript | std | time | 4 | 2 | 0 | 0 | 0 | 0 | 2 | 50.00 |
| typescript | std | types | 171 | 0 | 0 | 0 | 0 | 0 | 171 | 0.00 |

## Top 50 units by unmapped rows

| Language | Scope | Unit | Unmapped | Rows |
| :--- | :--- | :--- | ---: | ---: |
| go | std | `syscall` | 3508 | 3840 |
| c | std | `elf.h` | 3410 | 3410 |
| rust | libraries | `libc::unix::hurd` | 2770 | 2772 |
| rust | libraries | `libc::unix::linux_like::android` | 2620 | 2622 |
| rust | libraries | `libc::unix::bsd::apple` | 2526 | 2528 |
| java | std | `java.util` | 2397 | 2418 |
| rust | libraries | `libc::fuchsia` | 2357 | 2359 |
| java | std | `java.lang` | 2277 | 2481 |
| rust | libraries | `libc::unix::bsd::freebsdlike::freebsd` | 2181 | 2181 |
| rust | libraries | `libc::unix::aix` | 2163 | 2166 |
| go | libraries | `go.opentelemetry.io/otel/semconv/v1.31.0` | 2024 | 2024 |
| go | libraries | `go.opentelemetry.io/otel/semconv/v1.30.0` | 1982 | 1982 |
| rust | libraries | `libc::unix::linux_like::linux` | 1938 | 1938 |
| go | libraries | `go.opentelemetry.io/otel/semconv/v1.27.0` | 1727 | 1727 |
| go | libraries | `go.opentelemetry.io/otel/semconv/v1.28.0` | 1718 | 1718 |
| rust | libraries | `libc::unix::solarish` | 1690 | 1691 |
| rust | libraries | `libc::unix::nto` | 1676 | 1676 |
| go | libraries | `go.opentelemetry.io/otel/semconv/v1.34.0` | 1582 | 1582 |
| go | libraries | `go.opentelemetry.io/otel/semconv/v1.33.0` | 1559 | 1559 |
| go | libraries | `go.opentelemetry.io/otel/semconv/v1.26.0` | 1535 | 1535 |
| go | libraries | `go.opentelemetry.io/otel/semconv/v1.32.0` | 1524 | 1524 |
| go | libraries | `go.opentelemetry.io/otel/semconv/v1.25.0` | 1503 | 1503 |
| rust | libraries | `libc::unix::cygwin` | 1395 | 1398 |
| go | libraries | `go.opentelemetry.io/otel/semconv/v1.24.0` | 1391 | 1391 |
| java | std | `java.util.concurrent` | 1360 | 1360 |
| java | std | `java.sql` | 1286 | 1300 |
| rust | libraries | `libc::psp` | 1230 | 1230 |
| rust | libraries | `libc::unix::linux_like` | 1185 | 1186 |
| rust | libraries | `libc::unix::bsd::freebsdlike` | 1162 | 1163 |
| c | std | `math.h` | 1143 | 1143 |
| rust | libraries | `libc::vxworks` | 1089 | 1092 |
| rust | libraries | `libc::unix::linux_like::linux_l4re_shared` | 1075 | 1075 |
| rust | libraries | `libc::unix::haiku` | 1072 | 1073 |
| java | std | `java.io` | 1034 | 1036 |
| rust | libraries | `libc::unix::bsd::netbsdlike::netbsd` | 1026 | 1026 |
| go | libraries | `go.opentelemetry.io/otel/semconv/v1.23.0` | 979 | 979 |
| go | libraries | `go.opentelemetry.io/otel/semconv/v1.23.1` | 979 | 979 |
| go | libraries | `go.opentelemetry.io/otel/semconv/v1.22.0` | 967 | 967 |
| rust | libraries | `libc::unix::linux_like::emscripten` | 922 | 922 |
| java | std | `java.time` | 906 | 911 |
| rust | libraries | `libc::unix::bsd::netbsdlike::openbsd` | 886 | 886 |
| go | libraries | `go.opentelemetry.io/otel/semconv/v1.21.0` | 861 | 861 |
| rust | libraries | `libc::unix::redox` | 845 | 847 |
| java | std | `java.net` | 818 | 832 |
| rust | libraries | `libc::wasi` | 801 | 804 |
| go | libraries | `go.opentelemetry.io/otel/semconv/v1.20.0` | 772 | 772 |
| java | std | `java.security` | 758 | 759 |
| go | libraries | `go.opentelemetry.io/otel/semconv/v1.19.0` | 737 | 737 |
| go | libraries | `go.opentelemetry.io/otel/semconv/v1.18.0` | 714 | 714 |
| go | libraries | `go.opentelemetry.io/otel/semconv/v1.17.0` | 712 | 712 |

## Rows claimed per Vetra module

A row claims a module when its status is built, subset, stub or blocked (out of scope and unmapped rows claim none).

| Module | Rows claimed | Built | Subset | Stub | Blocked |
| :--- | ---: | ---: | ---: | ---: | ---: |
| `core/os_services` | 621 | 68 | 553 | 0 | 0 |
| `core/unix_services` | 334 | 59 | 275 | 0 | 0 |
| `core/clib/text` | 229 | 209 | 20 | 0 | 0 |
| `core/fs` | 140 | 71 | 58 | 0 | 11 |
| `core/clib` | 132 | 0 | 0 | 0 | 132 |
| `core/lang_services` | 108 | 8 | 89 | 0 | 11 |
| `core/windows_services` | 95 | 92 | 3 | 0 | 0 |
| `core/logging_lib` | 82 | 7 | 73 | 2 | 0 |
| `core/clib/system` | 81 | 64 | 17 | 0 | 0 |
| `core/string/methods` | 77 | 52 | 25 | 0 | 0 |
| `core/serialization_marshal` | 71 | 2 | 69 | 0 | 0 |
| `core/io` | 61 | 13 | 46 | 0 | 2 |
| `core/http_servers` | 53 | 4 | 49 | 0 | 0 |
| `core/memory/ops_casting` | 51 | 45 | 6 | 0 | 0 |
| `core/time` | 51 | 51 | 0 | 0 | 0 |
| `_base/errors` | 49 | 37 | 2 | 1 | 9 |
| `core/identifiers` | 46 | 18 | 28 | 0 | 0 |
| `_base/stdio` | 41 | 8 | 32 | 0 | 1 |
| `_base/os` | 40 | 0 | 40 | 0 | 0 |
| `core/url_tools` | 34 | 0 | 34 | 0 | 0 |
| `core/mail_protocols` | 33 | 0 | 31 | 0 | 2 |
| `crypto/secure_transport/transport` | 31 | 0 | 25 | 6 | 0 |
| `core/cli_args` | 28 | 6 | 22 | 0 | 0 |
| `core/testing` | 28 | 2 | 24 | 2 | 0 |
| `core/data_structures` | 27 | 1 | 15 | 0 | 11 |
| `core/generic_programming` | 27 | 0 | 24 | 0 | 3 |
| `core/sys_runtime` | 27 | 1 | 26 | 0 | 0 |
| `core/platform_info` | 24 | 2 | 21 | 1 | 0 |
| `core/builtins_ref` | 22 | 0 | 22 | 0 | 0 |
| `core/regex` | 22 | 0 | 13 | 0 | 9 |
| `core/memory/resources` | 21 | 20 | 1 | 0 | 0 |
| `core/text_locale` | 20 | 20 | 0 | 0 | 0 |
| `crypto/primitives/hash` | 20 | 17 | 3 | 0 | 0 |
| `core/import_system` | 19 | 8 | 2 | 0 | 9 |
| `systems/process/host` | 19 | 11 | 1 | 7 | 0 |
| `core/clib/data` | 18 | 18 | 0 | 0 | 0 |
| `core/contextvars` | 18 | 17 | 1 | 0 | 0 |
| `systems/process` | 18 | 7 | 11 | 0 | 0 |
| `core/interactive_shell` | 13 | 2 | 11 | 0 | 0 |
| `core/legacy_net_clients` | 13 | 4 | 9 | 0 | 0 |
| `stdlib/net` | 13 | 0 | 13 | 0 | 0 |
| `_base/time` | 10 | 9 | 1 | 0 | 0 |
| `core/encoding` | 10 | 0 | 10 | 0 | 0 |
| `core/native_ffi` | 10 | 4 | 6 | 0 | 0 |
| `file/xml_html` | 9 | 2 | 7 | 0 | 0 |
| `_base/diag` | 8 | 8 | 0 | 0 | 0 |
| `core/concurrency` | 8 | 3 | 5 | 0 | 0 |
| `core/data_structures/span_view` | 8 | 8 | 0 | 0 | 0 |
| `_base/algorithm/search` | 7 | 5 | 2 | 0 | 0 |
| `core/data_structures/stack` | 7 | 7 | 0 | 0 | 0 |
| `_base/mem` | 6 | 6 | 0 | 0 | 0 |
| `core/zoneinfo` | 6 | 6 | 0 | 0 | 0 |
| `crypto/secure_transport/certificate` | 6 | 5 | 1 | 0 | 0 |
| `devtools/debugger` | 6 | 0 | 0 | 6 | 0 |
| `devtools/terminal_ui` | 6 | 0 | 0 | 6 | 0 |
| `net/directory_services` | 6 | 5 | 1 | 0 | 0 |
| `core/strings_format` | 5 | 2 | 3 | 0 | 0 |
| `crypto/core` | 5 | 0 | 3 | 0 | 2 |
| `net/net` | 5 | 0 | 5 | 0 | 0 |
| `core/annotationlib` | 4 | 4 | 0 | 0 | 0 |
| `core/data_structures/tree/cell_access` | 4 | 4 | 0 | 0 | 0 |
| `core/utilities` | 4 | 3 | 1 | 0 | 0 |
| `crypto/primitives/cipher` | 4 | 4 | 0 | 0 | 0 |
| `crypto/primitives/curve` | 4 | 4 | 0 | 0 | 0 |
| `devtools/profiler` | 4 | 0 | 0 | 4 | 0 |
| `math/advanced_math/common` | 4 | 4 | 0 | 0 | 0 |
| `_base/re` | 3 | 1 | 2 | 0 | 0 |
| `core/config_readers/toml_reader` | 3 | 3 | 0 | 0 | 0 |
| `db/orm` | 3 | 0 | 0 | 0 | 3 |
| `db/orm/sql` | 3 | 1 | 2 | 0 | 0 |
| `devtools/type_checker` | 3 | 0 | 0 | 3 | 0 |
| `file/text_markdown` | 3 | 0 | 3 | 0 | 0 |
| `_base/concurrency` | 2 | 0 | 2 | 0 | 0 |
| `_base/container/string` | 2 | 2 | 0 | 0 | 0 |
| `_base/fs` | 2 | 0 | 2 | 0 | 0 |
| `_base/generics` | 2 | 2 | 0 | 0 | 0 |
| `_base/sync` | 2 | 2 | 0 | 0 | 0 |
| `backend/api` | 2 | 0 | 0 | 2 | 0 |
| `core/algorithms/base/iterator` | 2 | 2 | 0 | 0 | 0 |
| `core/data_structures/heap` | 2 | 2 | 0 | 0 | 0 |
| `core/debug` | 2 | 0 | 0 | 0 | 2 |
| `core/future_typing_annotations` | 2 | 2 | 0 | 0 | 0 |
| `core/syntax_highlighting` | 2 | 0 | 2 | 0 | 0 |
| `core/user_credentials` | 2 | 1 | 1 | 0 | 0 |
| `db/core` | 2 | 2 | 0 | 0 | 0 |
| `db/nosql` | 2 | 0 | 2 | 0 | 0 |
| `db/vector_index` | 2 | 2 | 0 | 0 | 0 |
| `devtools/testing` | 2 | 0 | 0 | 2 | 0 |
| `file/json_jsonl` | 2 | 2 | 0 | 0 | 0 |
| `file/yaml_toml_ini` | 2 | 0 | 2 | 0 | 0 |
| `graphics_flow/graphics` | 2 | 0 | 2 | 0 | 0 |
| `math/linalg/vectors_matrices` | 2 | 2 | 0 | 0 | 0 |
| `_base/encoding` | 1 | 0 | 1 | 0 | 0 |
| `core/errors` | 1 | 1 | 0 | 0 | 0 |
| `core/sync/lazy` | 1 | 1 | 0 | 0 | 0 |
| `crypto/primitives/cipher/aes` | 1 | 0 | 1 | 0 | 0 |
| `devtools/code_quality` | 1 | 0 | 0 | 1 | 0 |
| `file/archive_bundle` | 1 | 0 | 0 | 0 | 1 |
| `file/csv_tsv` | 1 | 1 | 0 | 0 | 0 |
| `math/numerics/base` | 1 | 0 | 1 | 0 | 0 |
| `net/http_client` | 1 | 0 | 0 | 0 | 1 |
| `net/message_queue` | 1 | 1 | 0 | 0 | 0 |
| `vetra/std/core/html_entities` | 1 | 0 | 0 | 1 | 0 |
