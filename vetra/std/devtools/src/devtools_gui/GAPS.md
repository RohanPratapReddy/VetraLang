# devtools_gui: status of the document sections

`done`, `subset`, `blocked`. Rigorous tests still to write: every error code, edge corpora, comparison with reference tools, property tests.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 7 DevtoolsGuiError | done | codes 10600 .. 10619 |
| 2.1 layout debugger | subset | rect overlap |
| 6 overdraw auditor | subset | area ratio |
| 5.2 snapshots | subset | byte tolerance compare, no SSIM (floats) |
| 4 input | subset | duplicate chord check |
| 1 architectures, 3 shell, 5.1 inspector, a11y bridge | blocked | needs windowing, OS, closures; stubs |
