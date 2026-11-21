# vbf_module_hex: interfaces and conventions

Facade `../module_hex/vpi.vtra` (import `$vbf::module_hex`), parts codec and report; level one; docs/platform/vbf/29 section 12. codec: `vbf_hex_decode`, `vbf_hex_encode`, `vbf_hex_next`. report: `VbfHexReport`, `vbf_hex_verify`, `vbf_hex_line`, `vbf_hex_listing`. A cell may hold several modules separated by `|` or `;`. Capacity: 262144 bytes per module, 64 semantic hashes in a report.
