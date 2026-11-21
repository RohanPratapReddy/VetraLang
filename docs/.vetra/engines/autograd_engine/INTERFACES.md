# autograd_engine engine: interfaces and conventions

Facade `../autograd_engine.vtra`, parts catalog errors stubs update in this folder. Import `$import: $eb::autograd_engine;` (compile with `--root eb=<vetra>/engines/autograd_engine`, plus the roots named in the facade header). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else the registered band number of `errors.vtra`); `Result[T, E]`, enums with payloads, classes, floats, async handles and `$stmac` of the doc become status codes, out parameters, `uint64` or Q16 `int64` forms and functions with the engine prefix.

Reused libraries: std/ml_dl deep_learning (tensors parts) (container exclusivity), deep_learning (Q16 learning rate schedules).

Functions (catalog): autograd_optimizer_integer autograd_mode_check autograd_mode_needs_backward autograd_mode_mem_percent autograd_exec_class 

Float64 steps: autograd_adam_step autograd_adamw_step autograd_lion_step autograd_unscale autograd_cosine_lr (level six).
Stubs (answer the not-implemented status): autograd_backward autograd_step autograd_shampoo_step autograd_vjp_register autograd_jvp autograd_gradcheck autograd_rollback_ckpt autograd_dni_attach autograd_feedback_alignment autograd_forward_forward autograd_reversible_backward autograd_allreduce_grads autograd_shadow_ring_step autograd_state_dict

Functions (update): autograd_isqrt autograd_param_exclusive autograd_grad_check autograd_sgd_step autograd_clip_value autograd_clip_norm autograd_accum_step_now autograd_scaler_update autograd_ckpt_segment autograd_ckpt_boundary autograd_lr autograd_loss_spike autograd_quant_range 

Tables: `pipeline.tbl` (name, execution class, built or stub).
