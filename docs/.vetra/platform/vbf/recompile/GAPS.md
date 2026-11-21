# vbf_recompile: status against docs/platform/vbf/15-cross-platform-recompilation-procedure.md

| Part of the document | Status |
| :--- | :--- |
| the whole document (the recompilation procedure over lowering) | blocked: stub only, not built in this pass; needs the module model and the writer, reader and verifier that exist now |
| rigorous tests | open |

Done in `vbf_logic::passes`: the ten-step driver over closures, failing closed with undo of the finished steps; the step bodies need seal, lowering and link.
