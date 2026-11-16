# vdk_linkcore: interfaces

Package `$vdk::vdk_linkcore` (`$pub` children `link`, `drive`); language level 8 (generics, traits, closures), so the importing root is compiled at level 8. Root `vdk=<vetra>/platform/vdk/src`.

`link`: `Result[T, E]`, `LinkObj LinkSet LinkLayout`, `lc_obj_init lc_obj_define lc_obj_ref lc_obj_section lc_set_init lc_set_add lc_resolve lc_layout lc_run`, trait `RelocRule` (`Rel32`, `Rel64`), `lc_reloc[T: RelocRule]`, `lc_map[T, U]`. Errors are the registry numbers of `vdk_layout/errors`.
`drive`: trait `StageDriver`, `vdk_pipe_run[T: StageDriver]` with a `fn(int64) -> void` observer.
Tests: `tests/platform/vdk/linkcore_vectors`, `pipedrive_vectors`.
