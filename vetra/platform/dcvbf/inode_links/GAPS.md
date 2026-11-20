# dcvbf_inode_links: status against docs/platform/dcvbf/21

| Item | Status |
| :--- | :--- |
| RLNK rows, owner table, encode decode, merge, renumber, navigation, VR.01 to VR.05 | done; VR.05 uses the inode id as the PERR key (the document equates inode id and lower uid) |
| VR.06 code rows, VR.08 spelling bytes, VR.10 range order by rank, VR.11 ranks and raw tokens of the macro call | done over the extension columns (code, spelling, rank) of the RLNK rows (dcv_lnk_verify_ext) |
| VR.07 token records, VR.09 trivia positions, VR.12 print and re-lower, the canonical alias group of VR.06 | open: they need the token, trivia and printer data |
| per function AEAD segments, fix-up rows in the stream, tier handling | open (crypto part is a stub) |
| tests | tests/platform/dcvbf/check_rows.vtra

Update (revision 2.2 inode format): VR.07 token records, VR.09 trivia positions and the range rule (VR.10 with the nesting rule of the VBF file over the source range column) are done in `verify_tokens.vtra`; VR.12 print and re-lower is done in `emit/inode_verify.vtra` (canonical and exact text against the recorded hashes). VR.06 canonical alias group is checked through the code and spelling columns only. The VI rules that touch recovery are the range nesting rule (done, VR.10) and the code set rule VI.20 (VR.06). RLNK limits are 128 rows and 512 nodes. Queries on inode ids (parent, children, subtree, ancestors, callers, callees, uses, defs, type, scope, range, inode at an offset, edits with conflict detection, rename, hover) are in `queries.vtra`; refactoring beyond rename is expressed as token range replacements (`dcv_iq_replace`); no semantic checks (type, visibility) on an edit.

Decision (RLNK id 64): kind 64 is adopted as the final id, `OPTIONAL` set by writers, band 48 to 63 closed, next kind 65; error band stays full and RLNK reuses `ERR_DCV_MANIFEST_INVALID` and `ERR_DCV_SOURCE_INVALID` (docs/platform/dcvbf/21).
