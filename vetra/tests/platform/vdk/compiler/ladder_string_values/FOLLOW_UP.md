# Follow-up of language level 14 (string values)

## Not built

See `platform/vdk/compiler/spec/level_fourteen_string_values.md` section 5. The interpreter bytecode compiler reuses the front end parts only; the ordering code is in the back end part `string_walker`, so `platform/vvm/interpreter/unit/vmtool.vtra` is regenerated but gains no part.
