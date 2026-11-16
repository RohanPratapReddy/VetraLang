# vbf_logic: interfaces

Package `$import: $vbf::vbf_logic;`, language level eight; roots compile at level eight or higher. Parts: `ops` (checked, saturating, rotate, bit count, float64), `layout_union` (VbfLay, union, enum, option, offset), `order` (generic sorted, sort, dedup with closure), `codec` (trait VbfCodec, VbfStore, VbfZstd), `tools` (command table, dispatch, exit), `passes` (trait VbfStage, recompile driver). Result and Option come from `vbf_version`. Signatures are in the head comment of each part. Error codes are small local numbers (1, 2, 110, 113) pending the registry.
