# vmem_succinct_store: interfaces and conventions

Package `vpi.vtra`, parts in this folder (module list in `vpi.vtra`). Source: `docs/engines/vmem-compressed-succinct-store-note.md`. Status is an int64 (0 success, else a band value of `errors.vtra`); classes, enums, async handles, `$stmac` and floats-as-objects of the document become status codes, out parameters, caller slabs of words and functions with the module prefix. Nothing allocates and nothing calls the operating system.

Functions (errors): 

Functions (pack): vms_rank_alphabet vms_width_bits vms_nibble_set vms_nibble_get vms_popcount vms_rank vms_select vms_bit_set vms_view_check 

Functions (stubs): vms_wavelet_build vms_fm_index_build vms_simd_memmem vms_gpu_scan vms_mmap_mount vms_grammar_compress 

