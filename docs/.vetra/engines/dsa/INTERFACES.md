# dsa: interfaces and conventions

Package `vpi.vtra`, parts in this folder (module list in `vpi.vtra`). Source: `docs/engines/dsa-engine.md`. Status is an int64 (0 success, else a band value of `errors.vtra`); classes, enums, async handles, `$stmac` and floats-as-objects of the document become status codes, out parameters, caller slabs of words and functions with the module prefix. Nothing allocates and nothing calls the operating system.

Functions (algo): dsae_lower_bound dsae_upper_bound dsae_sift dsae_heap_sort dsae_is_sorted dsae_uf_init dsae_uf_find dsae_uf_union dsae_kmp_find dsae_gcd dsae_mod_pow dsae_edit_distance 

Functions (errors): 

Functions (fsm): dsae_fsm_next 

Functions (slab): dsae_slab_init dsae_slab_alloc dsae_slab_valid dsae_slab_free 

Functions (stubs): dsae_simd_sort dsae_gpu_sort dsae_external_sort dsae_work_steal_run dsae_async_park dsae_gpu_graph_kernel dsae_suffix_array_build dsae_geometry_kernel 

