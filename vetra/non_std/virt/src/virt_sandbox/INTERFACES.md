# virt_sandbox module: interfaces and conventions

Facade `../virt_sandbox.vtra`, parts `errors`, `seccomp`. Import `$import: $ns::virt_sandbox;` (compile with `--root ns=<vetra>/non_std/virt/src`). Status values are `int64`: 0 success, else the band number 10920 .. 10939. The filter compiler is incremental (`vsb_compile_begin`, `vsb_compile_nr` per allowed syscall, `vsb_compile_end`) because lists of numbers need arrays of structs or generics. Output is the classic BPF byte layout (eight bytes per instruction). Function list at the top of `seccomp.vtra`.

`typed` (level 8): `Option`, `Result`, `SandboxHost`, `NoSandboxHost`, `vsb_compile_list`, `vsb_jail`, `vsb_caps_each`.
