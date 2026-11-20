# dcvbf_inode_links: status against docs/platform/dcvbf/21

| Item | Status |
| :--- | :--- |
| RLNK rows, owner table, encode decode, merge, renumber, navigation, VR.01 to VR.05 | done; VR.05 uses the inode id as the PERR key (the document equates inode id and lower uid) |
| VR.06 code rows, VR.08 spelling bytes, VR.10 range order by rank, VR.11 ranks and raw tokens of the macro call | done over the extension columns (code, spelling, rank) of the RLNK rows (dcv_lnk_verify_ext) |
| VR.07 token records, VR.09 trivia positions, VR.12 print and re-lower, the canonical alias group of VR.06 | open: they need the token, trivia and printer data |
| per function AEAD segments, fix-up rows in the stream, tier handling | open (crypto part is a stub) |
| tests | tests/platform/dcvbf/check_rows.vtra
