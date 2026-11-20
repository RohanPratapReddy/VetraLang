# Language level 1a: diagnostics

The messages that exist only above level 0. Text, tag and key are the rows of `ladder_messages.table` (the machine-readable copy; the generator turns key `diag_x` into `MSG_X`). All are single-error, one line `[ERR_BOOT_0nn] <message> (<source>:<line>)`; the source is the unit that contains the offending token (`argv[1]` verbatim for the root). Every message of level 0 that a level-1a construct can also raise keeps its text and line rule (examples: `unknown name`, `expected ';'`, `redefinition of a parameter or local variable in the same function`, `declarations are not allowed inside a function body`, `void is not a valid variable type`, `the left side of <- must be a variable or a struct field`, `$break outside of a loop`, `unexpected end of file inside a block (missing '}')`).

Gating: a construct whose feature is off (or the level is 0) raises the level-0 message of the primitive compiler, never one below.

| Key | Tag | Message | Line |
| :--- | :-: | :--- | :--- |
| `lang.misplaced` | 1 | the language level pragma must be the first statement of the root unit | the pragma or keyword |
| `lang.malformed` | 1 | malformed language level pragma | the pragma or keyword |
| `lang.unavailable` | 1 | language level is not available in this compiler | the pragma or keyword |
| `lang.exceeds` | 1 | language level pragma exceeds --lang | the pragma or keyword |
| `unit.level` | 1 | unit level differs from the root | the import or export statement (unit.level: the pragma in that unit) |
| `import.path` | 1 | invalid import path | the import or export statement (unit.level: the pragma in that unit) |
| `import.form` | 1 | unsupported import form | the import or export statement (unit.level: the pragma in that unit) |
| `import.root` | 1 | unknown import root | the import or export statement (unit.level: the pragma in that unit) |
| `import.cycle` | 1 | import cycle | the import or export statement (unit.level: the pragma in that unit) |
| `import.depth` | 2 | imports nested deeper than 64 levels | the import or export statement (unit.level: the pragma in that unit) |
| `import.count` | 2 | more than 4096 units | the import or export statement (unit.level: the pragma in that unit) |
| `import.read` | 6 | cannot read imported unit | the import or export statement (unit.level: the pragma in that unit) |
| `export.malformed` | 1 | malformed $export statement | the import or export statement (unit.level: the pragma in that unit) |
| `const.type` | 1 | a constant must have an integer or bool type | the offending token of the initializer (const.type: the type name) |
| `const.notconst` | 1 | not a constant expression | the offending token of the initializer (const.type: the type name) |
| `const.cycle` | 1 | constant definition cycle | the reference that closes the cycle |
| `const.div` | 1 | division by zero or overflow in a constant expression | the offending token of the initializer (const.type: the type name) |
| `const.range` | 1 | constant value does not fit the declared type | the offending token of the initializer (const.type: the type name) |
| `sized.narrowing` | 1 | E1042 implicit narrowing conversion; use an explicit cast | the line of the first token of the converted expression |
| `sized.literal` | 1 | integer literal does not fit the type | the line of the first token of the converted expression |
| `lex1.suffix.range` | 1 | integer literal does not fit its suffix type | the line of the literal (for an unterminated one: where it opened) |
| `cast.invalid` | 1 | invalid cast | the type name after as |
| `char.empty` | 1 | empty character literal | the line of the literal (for an unterminated one: where it opened) |
| `char.multi` | 1 | character literal has more than one character | the line of the literal (for an unterminated one: where it opened) |
| `char.unterminated` | 1 | unterminated character literal | the line of the literal (for an unterminated one: where it opened) |
| `char.newline` | 1 | newline in character literal | the line of the literal (for an unterminated one: where it opened) |
| `char.escape` | 1 | invalid escape sequence in character literal | the line of the literal (for an unterminated one: where it opened) |
| `char.utf8` | 1 | invalid UTF-8 in character literal | the line of the literal (for an unterminated one: where it opened) |
| `escape.unicode` | 1 | invalid unicode escape | the line of the literal (for an unterminated one: where it opened) |
| `bytes.nonascii` | 1 | non-ASCII byte in a byte string literal | the line of the literal (for an unterminated one: where it opened) |
| `cstr.nul` | 1 | NUL byte in a c-string literal | the line of the literal (for an unterminated one: where it opened) |
| `for.range` | 1 | for-loop bound does not fit the type of the loop variable | the bound expression |
| `switch.value` | 1 | switch on a value that is not an integer | the offending label or token |
| `switch.else` | 1 | more than one else arm in a switch | the offending label or token |
| `switch.arm` | 1 | expected $case or else in a switch | the offending label or token |
| `case.range` | 1 | case label does not fit the type of the scrutinee | the offending label or token |
| `case.empty` | 1 | case range is empty | the offending label or token |
| `case.overlap` | 1 | duplicate or overlapping case label | the offending label or token |
| `case.outside` | 1 | $case is only allowed inside a $switch | the offending label or token |
| `params.many` | 1 | more than 255 parameters | the token that would start the next parameter |
| `args.many` | 1 | more than 255 call arguments | the token that would start the next argument |

Tags: `import.depth` and `import.count` are capacity errors (tag 2); `import.read` is a host error (tag 6, text followed by `: errno <n>`, line of the import statement in the importing unit; the path is not part of the text so the message is a fixed table row, `OD-17`); everything else is tag 1.

Precedence of detection (which error wins when several apply): lexical errors of a unit (in unit discovery order) before any grammar error; then pre-scan silent; then the main pass in token order of the merged stream; `function main is not defined` last. Within one unit load, `import.cycle`, `import.read`, `import.root` and `import.form` are raised when the loader processes the import (after that unit was lexed completely), before the parser starts.
