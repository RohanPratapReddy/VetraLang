# routing: status

| Section | Status | Notes |
| :-- | :-- | :-- |
| 3 header, 4 commands | built | payload field offsets are ours (the doc fixes only the header); opcodes pending owner |
| 5 completion, 7 async | built | pure tables over a caller clock; no threads |
| 6 machines | built | replica machine declares no end state (the doc lists absent as both initial and end) |
| 8 security | subset | one extent range per token |
| 9 ring0 | built as interface rows | actors renamed: controller decides |
| inline scalar launch arguments | not built | extent arguments only |
