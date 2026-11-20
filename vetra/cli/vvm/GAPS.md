# cmd_vvm: gaps

| Item | State |
| :--- | :--- |
| argument tables of vvm {run,verify,dis,debug,canon,rehash,sha256,crc32c,fuzz,version} | done |
| documented flag rules (see the header of commands.vtra) | done |
| execution | blocked: platform/vvm has no command-level entry points; `runtime`, `tools`, `image`, `asm` stay planned rows; the vvm global flag subset restriction is not enforced |
| duration and size values (`30m`, `4G`, ...) | done for `<dur>` and `<size>` options (`cli_parse_duration`, `cli_parse_size`; stored in the option number as ms or bytes); positional durations stay text |

Rigorous tests still to write: every option of every row against the document table (names, kinds, defaults), exit maps, the rules above, the library calls once bound.
