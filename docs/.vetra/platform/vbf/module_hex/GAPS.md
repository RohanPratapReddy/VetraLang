# vbf_module_hex: status

| Item | Status |
| :--- | :--- |
| command line program reading the whole CSV | not written: the package validates one cell; the CSV columns may not exist yet (the other agent adds them), a driver loops over rows with `vbf_hex_next` and `vbf_hex_verify` |
| semantic hash of functions with several blocks | not available (canonical_dataflow subset), the report counts only the functions that hash |
