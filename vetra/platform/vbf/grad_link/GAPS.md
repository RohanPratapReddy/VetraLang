# vbf_grad_link: status

| Item | Status |
| :--- | :--- |
| dead code elimination keeps linked derivatives | done: the module holds the GRAD and SEMH payloads (`ngrad`, `grad_bytes`, `nsemh`, `semh_bytes`, filled by `vbf_read`); `vbf_pass_dce` calls `vbf_grad_mark_keep` and `vbf_grad_renumber` and renumbers SEMH; `vbf_ext_attach_module` attaches the payloads to written bytes (the writer does not emit them). The merge does not remap GRAD and SEMH chunks and `vbf_link_run` does not carry them (the stream view keeps no optional chunks); identical function folding does not move rows to the representative |
| SEMH of modules with inlined bodies | `vbf_semh_build` inlines (`vbf_cd_prepare`): build from a copy of the module that is written |
| cross check against DCVBF | RALT rows against SEMH and RDER rows against GRAD are left to the caller |
| strip | no strip command knows kinds 42 and 43 yet (they are optional and never needed for code) |
