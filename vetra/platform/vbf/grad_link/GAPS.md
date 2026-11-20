# vbf_grad_link: status

| Item | Status |
| :--- | :--- |
| dead code elimination keeps linked derivatives | functions `vbf_grad_mark_keep` and `vbf_grad_renumber` exist and are tested; `vbf_pass_dce` and the merge do not call them because the module model holds no optional section (a driver that owns the section bytes calls them) |
| SEMH of modules with inlined bodies | `vbf_semh_build` inlines (`vbf_cd_prepare`): build from a copy of the module that is written |
| cross check against DCVBF | RALT rows against SEMH and RDER rows against GRAD are left to the caller |
| strip | no strip command knows kinds 42 and 43 yet (they are optional and never needed for code) |
