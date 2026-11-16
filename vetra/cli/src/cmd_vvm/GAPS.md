# cmd_vvm: gaps

| Item | State |
| :--- | :--- |
| argument tables of vvm {run,verify,dis,debug,canon,rehash,sha256,crc32c,fuzz,version} | done |
| documented flag rules (see the header of commands.vtra) | done |
| execution | blocked: platform/vvm has no command-level entry points; `runtime`, `tools`, `image`, `asm` stay planned rows; the vvm global flag subset restriction is not enforced |
| duration and size values (`30m`, `4G`, ...) | taken as text, not validated |

Rigorous tests still to write: every option of every row against the document table (names, kinds, defaults), exit maps, the rules above, the library calls once bound.
