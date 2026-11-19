# modern_agent_orchestration: interfaces and conventions

Package `vpi.vtra`, parts in this folder (module list in `vpi.vtra`). Source: `docs/engines/modern-agent-orchestration-engines.md`. Status is an int64 (0 success, else a band value of `errors.vtra`); classes, enums, async handles, `$stmac` and floats-as-objects of the document become status codes, out parameters, caller slabs of words and functions with the module prefix. Nothing allocates and nothing calls the operating system.

Functions (dag): maoe_bit maoe_waves maoe_all maoe_select_engine maoe_llm_calls 

Functions (errors): 

Functions (fsm): maoe_fsm_next 

Functions (stubs): maoe_planner_call maoe_solver_call maoe_sandbox_exec maoe_hitl_request maoe_tool_worker_run 

