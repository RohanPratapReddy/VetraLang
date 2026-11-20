# agentic_chain_and_graph: interfaces and conventions

Package `vpi.vtra`, parts in this folder (module list in `vpi.vtra`). Source: `docs/engines/agentic-chain-and-graph-engine.md`. Status is an int64 (0 success, else a band value of `errors.vtra`); classes, enums, async handles, `$stmac` and floats-as-objects of the document become status codes, out parameters, caller slabs of words and functions with the module prefix. Nothing allocates and nothing calls the operating system.

Functions (errors): 

Functions (fsm): agce_fsm_next 

Functions (pregel): agce_bit agce_next_active agce_run agce_reduce agce_ckpt_put agce_ckpt_at agce_rrf_score 

Functions (stubs): agce_llm_invoke agce_tool_node_run agce_lcel_fuse agce_vector_search agce_bm_search agce_stream_emit agce_ckpt_store_durable agce_interrupt_wait 

