# contextvars: status (vars | functions | classes)

| Name | Kind | Status | Note |
| :--- | :--- | :--- | :--- |
| `Token.MISSING` | var | built | `ctx_token_was_missing` |
| `ContextVar` | class | subset | id only; name/default with caller |
| `ContextVar.get/set/reset` | method | built | |
| `Token` (`var`, `old_value`) | class | built | |
| `Context` | class | subset | explicit buffers |
| `Context.copy/get/keys/values/items/len/contains` | method | built | index iteration |
| `Context.run` | method | stub | needs ambient current context (routine-local storage) |
| `copy_context` | function | built | `ctx_copy` |
