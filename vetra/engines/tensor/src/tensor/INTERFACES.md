# tensor engine: interfaces and conventions

Facade `../tensor.vtra`, parts einsum errors kernel shape stubs in this folder. Import `$import: $et::tensor;` (compile with `--root et=<vetra>/engines/tensor/src`, plus the roots named in the facade header). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else the registered band number of `errors.vtra`); `Result[T, E]`, enums with payloads, classes, floats, async handles and `$stmac` of the doc become status codes, out parameters, `uint64` or Q16 `int64` forms and functions with the engine prefix.

Reused libraries: std/ml_dl dl_core (numel, strides, broadcast, dtype size).

Functions (einsum): ten_is_label ten_einsum_parse ten_label_size ten_pair_cost ten_chain3_order 

Functions (kernel): ten_matmul_i64 ten_elementwise_i64 ten_diag_scale_i64 ten_promote ten_gemm_algo ten_arith_intensity ten_philox ten_bernoulli_keep 

Functions (shape): ten_matmul_shape ten_dot_check ten_tprod_shape ten_eig_check ten_diagconv_shape ten_diag_writable ten_reduce_shape ten_is_contiguous ten_numel 

Stubs (answer the not-implemented status): ten_matmul_f32 ten_matmul_bf16 ten_eigval ten_eigvec ten_einsum_order ten_einsum_run ten_conv ten_attention ten_softmax ten_normal_box_muller ten_graph_capture ten_fuse ten_stream_create ten_event_record ten_async_scalar_get ten_memory_schedule ten_defrag ten_allreduce ten_autotune ten_backward_hook ten_sparse_matmul 

Tables: `pipeline.tbl` (name, execution class, built or stub).
