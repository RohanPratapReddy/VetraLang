# cache: interfaces and conventions

Package `vpi.vtra`, parts in this folder (module list in `vpi.vtra`). Source: `docs/engines/cache-engine.md`. Status is an int64 (0 success, else a band value of `errors.vtra`); classes, enums, async handles, `$stmac` and floats-as-objects of the document become status codes, out parameters, caller slabs of words and functions with the module prefix. Nothing allocates and nothing calls the operating system.

Functions (errors): 

Functions (fsm): cachee_fsm_next 

Functions (paged): cachee_pages_for cachee_pool_init cachee_page_alloc cachee_page_share cachee_page_release cachee_page_needs_cow cachee_validate_crop cachee_delimiter_ok cachee_page_bytes 

Functions (policy): cachee_init cachee_find cachee_get cachee_victim cachee_put 

Functions (stubs): cachee_fanout_disk_open cachee_http_install cachee_redis_connect cachee_memcached_connect cachee_latent_kernel cachee_delta_kernel cachee_ssm_kernel cachee_quantize_state cachee_offload_layer 

