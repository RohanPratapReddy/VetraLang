# backprop_wube engine: interfaces and conventions

Facade `../backprop_wube.vtra`, parts catalog errors stubs update in this folder. Import `$import: $eb::backprop_wube;` (compile with `--root eb=<vetra>/engines/backprop_wube`, plus the roots named in the facade header). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else the registered band number of `errors.vtra`); `Result[T, E]`, enums with payloads, classes, floats, async handles and `$stmac` of the doc become status codes, out parameters, `uint64` or Q16 `int64` forms and functions with the engine prefix.

Reused libraries: std/ml_dl deep_learning (tensors parts) (container exclusivity), deep_learning (Q16 learning rate schedules).

Functions (catalog): wube_optimizer_integer wube_mode_check wube_mode_needs_backward wube_mode_mem_percent wube_exec_class 

Float64 steps: wube_adam_step wube_adamw_step wube_lion_step wube_unscale wube_cosine_lr (level six).
Stubs (answer the not-implemented status): wube_backward wube_step wube_shampoo_step wube_vjp_register wube_jvp wube_gradcheck wube_rollback_ckpt wube_dni_attach wube_feedback_alignment wube_forward_forward wube_reversible_backward wube_allreduce_grads wube_shadow_ring_step wube_state_dict

Functions (update): wube_isqrt wube_param_exclusive wube_grad_check wube_sgd_step wube_clip_value wube_clip_norm wube_accum_step_now wube_scaler_update wube_ckpt_segment wube_ckpt_boundary wube_lr wube_loss_spike wube_quant_range 

Tables: `pipeline.tbl` (name, execution class, built or stub).
