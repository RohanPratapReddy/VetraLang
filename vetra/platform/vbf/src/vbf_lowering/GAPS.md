# vbf_lowering: status against docs/platform/vbf/14-lowering-to-backends.md

| Part of the document | Status |
| :--- | :--- |
| the whole document (lowering of a verified module to the backend IR) | blocked: stub only, not built in this pass; needs the module model and the writer, reader and verifier that exist now |
| rigorous tests | open |

Done in `vbf_logic::passes`: the `VbfStage` trait and a generic stage runner; the real stages (VIR, LIR, machine IR) stay blocked.
