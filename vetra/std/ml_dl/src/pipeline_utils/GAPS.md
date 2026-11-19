# pipeline_utils: status of the document

Rigorous tests still to write: topological sort on random DAGs against an oracle, flag allocation overlap sweeps, mermaid forms with labels.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 0 foundations and error band | done | all codes |
| 1 package manifest | blocked | `$pkg` directive |
| 2 native `$pl` `$ppl` `$sig` containers | blocked | pipeline directives; lifecycle table in `plu_lifecycle_next` |
| 3 pipeline models, bridge, mermaid parser | subset | topo sort, single letter mermaid edges, binding table check; bridge stub |
| 4 permissions and MoE | subset | access matrix, trust, router check |
| 5 planes, 6 vpu_rust, 7 subsystems | stub | `plu_vpu_run`, hosts blocked |
| 8 lifecycle state machines | subset | table form |
| 9 translated utility modules (89) | blocked | classes, files, vpu hosts; `plu_save_pretrain`, `plu_migrate_pipeline` stubs |
