# string_dtype: interfaces

Package `vpi.vtra`; parts `layout` (record `Sd`, growth, construction, transcoding) and `ops` (slicing, search, mutation, case, compare, escape). Import `$import: $sc::string_dtype;` (`--root sc=<std/core/src>`). Language level 1. Names `sd_*`, `SD_*`.

Owned growth cannot allocate here: a push that does not fit returns `0 - 13327` and the caller runs `sd_reserve` with a larger slab (`sd_next_capacity` gives the size: doubling from 16, 64 byte multiples above 256). Search, compare, trim and split reuse `sv_*` of strings_format; transcoding reuses `enc_*` of encoding.
