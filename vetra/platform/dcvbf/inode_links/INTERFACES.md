# dcvbf_inode_links: interfaces and conventions

Facade `../inode_links/vpi.vtra` (import `$dcv::inode_links`), parts rows and nav; level one; docs/platform/dcvbf/21 (kind 64 RLNK). Rows keyed by VBF inode id (anchor node, file, range, trivia, tokens, name, symbol, node range) plus the node owner table. Navigation: syntax_of, inode_of_node, inode_at, tokens_of, trivia_of, name_of, symbol_of, references_of, children_of. Rules VR.01 to VR.05 in dcv_lnk_verify (ERR_DCV_SOURCE_INVALID). Merge appends rows with raised keys, owners and node ranges; renumber maps keys and sorts.

Revision 2.2 inode format additions: RLNK `cols` two (see `emit/INTERFACES.md`); `verify_tokens` (VR.07, VR.09, VR.10: `dcv_vr_tokens`, `dcv_vr_trivia`, `dcv_vr_ranges`) and `queries` (`dcv_iq_*`, `DcvEdit`).
