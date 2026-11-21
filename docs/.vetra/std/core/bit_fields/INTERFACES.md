# bit_fields: interfaces

Facade `vpi.vtra`; import `$import: $sc::bit_fields;`. Level 1, no allocation. Values are `uint64` holding a `bits` wide value (8, 16, 32 or 64).

* Status: 0 ok, 1 `ERR_BITF_RANGE` (only `bf_ishftc` reports it, through its `status` argument).
* `fields`: `bf_mask bf_btest bf_ibset bf_ibclr bf_ibits bf_mvbits bf_shiftl bf_shiftr bf_shifta bf_ishft bf_ishftc bf_dshiftl bf_dshiftr bf_merge_bits bf_maskl bf_maskr bf_popcnt bf_poppar bf_leadz bf_trailz bf_iall bf_iany bf_iparity`.
