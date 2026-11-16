# vbf_version: interfaces

Facade `../vbf_version.vtra`; language level 7 (generics). Roots that import it compile at level 8 or higher (`$lang: 8;` in the check files).

`result`: `Option[T]`, `Result[T, E]`, `vbf_res_is_ok[T, E]`, `vbf_res_unwrap_or[T, E]` (explicit instance arguments at call sites: no inference from calls).
`rules`: `vbf_version_accept(major, minor, req, opt) -> Result[uint64, int64]` (Err 103 or 105), `vbf_version_section(kind, optional) -> Result[bool, int64]` (Err 108), `vbf_version_opcode_ok`, `vbf_version_known_comp`.
