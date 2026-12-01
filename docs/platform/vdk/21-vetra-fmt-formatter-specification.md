# VDK: `vetra fmt`, THE CANONICAL FORMATTER (SPECIFICATION OF THE OUTPUT RULES)

- **NOTE (status)**: IMPLEMENTED as a reference tool. This file is the single formatter specification that [`9-documentation-formatting-and-lint-tools.md`](9-documentation-formatting-and-lint-tools.md) Section 3 asked for (**R6-VDK-17**). It defines the function `fmt` (source text to canonical text) completely enough for two independent implementations to agree byte for byte. Its identity string (`fmt_ident`, **R14-DCV2-04**, closed) is **`vfmt::0:0:0`**, chosen by the owner; the rules of this file are the rules of that identity and are frozen under it (Section 12). The reference implementation is `vetra/vdk/tools/vfmt/vfmt.vtra` (the tool `vfmt`, which is what the subcommand `vetra fmt` runs: `--stdin`, files, `--check`, `--write`, `--emit=files|stdout|diff`, `--json`, `--config`, `--print-ident`, `--ident=`); it passes the vectors of Section 14, the properties of Section 1 and the command line checks (`tests/vetrac/vfmt`).
- **NOTE (labels)**: every example pair is a **CONTRACT** vector: first derived by hand from the rules, and now **reproduced** byte for byte by the reference tool (every vector is also checked for idempotence). A difference between an implementation and a vector is a bug in the implementation or in this file, never silently accepted.
- **NOTE (decisions)**: where the conventions leave a choice open, this file takes the choice marked **Decision (default)** with its reason, and lists all of them in Section 16 so that the owner can overrule one without reading the rest.

## Table of Contents

1. [Purpose and Contract](#1-purpose-and-contract)
2. [The Input Model](#2-the-input-model)
3. [Whole-File Rules](#3-whole-file-rules)
4. [Statements and Blocks](#4-statements-and-blocks)
5. [Lines, Groups and Continuation](#5-lines-groups-and-continuation)
6. [Token Spacing](#6-token-spacing)
7. [Declarations and Member Lists](#7-declarations-and-member-lists)
8. [Imports and Exports](#8-imports-and-exports)
9. [Comments, Docstrings and Literals](#9-comments-docstrings-and-literals)
10. [Blank Lines](#10-blank-lines)
11. [What `fmt` Does Not Do](#11-what-fmt-does-not-do)
12. [The Identity and Its Rules of Change](#12-the-identity-and-its-rules-of-change)
13. [Command Behaviour](#13-command-behaviour)
14. [The Conformance Suite](#14-the-conformance-suite)
15. [Relation to `compl-tree/1`](#15-relation-to-compl-tree1)
16. [Decisions to Confirm](#16-decisions-to-confirm)
17. [Cross-Links](#17-cross-links)
- [Appendix A: The Closed Word Classes](#appendix-a-the-closed-word-classes)

---

# 1. Purpose and Contract

`fmt` turns the text of one source file into its **canonical text**. The canonical text is what the compiler regenerates when it recovers a module (round-trip level `canonical`, [`../dcvbf/4-round-trip-fidelity-levels.md`](../dcvbf/4-round-trip-fidelity-levels.md)), so `fmt` must be a pure, frozen function.

| Property | Statement |
| :--- | :--- |
| **Pure** | the output depends only on the input bytes and on the identity; not on the file name, the directory, the clock, the locale, other files or a configuration file |
| **Total on scannable text** | any file whose delimiters balance and whose strings and block comments terminate has a canonical text (Section 2.4); anything else is refused with no output |
| **Idempotent** | `fmt(fmt(x)) == fmt(x)` for every `x` |
| **Token preserving** | the sequence of tokens of `fmt(x)`, with comments and literals as tokens, equals the sequence of `x` except for the **closed list of edits** of Section 11.1 (insert `;`, insert braces, drop empty statements, reorder import and export runs); no identifier, number, string, character or operator spelling ever changes |
| **Comment preserving** | every comment is kept, with its bytes (Section 9); a comment never moves to another statement |
| **Layout only** | for every `x`, `fmt(x)` is accepted by the compiler exactly when `x` is, and compiles to the same module |
| **Conformance** | an implementation is an implementation of the identity when it passes the suite of Section 14 and the properties above on the fuzz corpus of that suite |

The formatter works on the **token stream plus the trivia** (comments, blank lines, line ends) and on the nesting that the scanner already computes (statements, blocks, groups). It does not build an AST ([`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) Section 3.3). Where a rule needs more than the token before and after a position, it names the structure it uses.

---

# 2. The Input Model

## 2.1 Units

The scanner splits the file into **units**, in source order: tokens, comments, and the separators between lines. A token is one of: a **word** (identifier, `$word`, `@word`, keyword, `true`, `false`), a **number**, a **string** (any flavour, including triple-quoted), a **character**, an **operator** (longest match of the operator table of [`../../conventions/constants,notations-and-operators.md`](../../conventions/constants,notations-and-operators.md)), a **delimiter** (`(` `)` `[` `]` `{` `}`), a **comma**, a **semicolon**, a **colon** (`:` or `::`), a **dot** (`.`).

A comment is a **line comment** (`#` to the end of the line), a **block comment** (`/? ... ?/`), or a **doc string** (`'''...'''`, `"""..."""` in the position of 9.2 of the notation document). Whitespace is not a unit; only its **line breaks** matter, as counted blank lines (Section 10).

## 2.2 Statements

A statement ends at an explicit `;`, or at a line end where all delimiters balance and the last non-comment token is not a continuation operator and the next line does not begin with a binary operator, a dot or `$else` (the EOL rule of 9.3 of the notation document, unchanged), or at the `}` that closes a block that ends it. A **simple statement** is a statement that does not end with a block; a **compound statement** ends with a block.

## 2.3 Groups and blocks

A **group** is a balanced pair `( )`, `[ ]` or `{ }` and everything inside. A brace group is either a **block** or a **literal group**, decided by the rule BL-1:

| Rule | A brace group is a **block** when |
| :--- | :--- |
| BL-1a | the first word of the statement (after the words of the class MODIFIER) is a word of the closed class DECL (a declaration that has a body) or CTL (Appendix A) and the group is the last top-level brace group of the statement header; a statement that begins with a word of the class BINDKW (`$var`, `$const`, `$import`, `$export`, ...) has **no** block header, so its brace groups are literal groups |
| BL-1b | the token before `{` is `)`, a word of the class BLOCKKW (`$else`, `$loop`, `$unsafe`, `$comptime`, ... Appendix A), or the operator `=>` |

Every other brace group is a **literal group** (a struct literal, a set, a dictionary, an export list, an import name list). The class of a group is decided by the text alone, before any layout.

## 2.4 Refusal

If the file has an unbalanced delimiter, an unterminated string, character or block comment, or a `}` with no opener, `fmt` prints one diagnostic (`E0813` for an unterminated triple-quoted string, the delimiter diagnostics of the lexer otherwise), writes **nothing**, and exits `1` (Section 13). A file with only syntax errors that the scanner accepts (a statement the parser would reject) **is formatted**: `fmt` never needs the parser.

---

# 3. Whole-File Rules

| Rule | Statement |
| :--- | :--- |
| F-1 | the output is UTF-8; a leading byte order mark is **dropped**; every line end is `LF` (`CRLF` and `CR` become `LF`); a form feed or other control character outside a string or comment is an error of the lexer, not of `fmt` |
| F-2 | no line ends with a space or a tab; whitespace between tokens is rewritten by Section 6; **tabs outside strings and comments never appear in the output** |
| F-3 | the output ends with exactly one `LF`, unless it is empty; a file with no unit prints zero bytes |
| F-4 | a first line that starts with `#!` is kept as written (it is a tool line, Section 9.4) and is followed by the rest as usual |
| F-5 | the order of the statements of a file is kept, except for the runs of Section 8 |
| F-6 | the file is formatted as one statement list at indent 0; a `$module` or `$lang` line is an ordinary statement |

---

# 4. Statements and Blocks

## 4.1 Indent

One indent level is **four spaces**. Nothing else is an indent: no tab, no alignment of tokens in columns, no alignment of `<-` or of comments across lines. A statement in a block of depth `d` begins at column `4d`.

## 4.2 One statement per line

Every statement begins on a line of its own, at the indent of its block. Two statements that were on one line (`a(); b();`) are put on two lines. A leading comment of a statement is on the line before it (Section 9.3).

## 4.3 Blocks

A block is written `header {`, then the statements one per line at the next indent, then `}` on a line of its own at the indent of the header. The `{` is always on the line of the last token before it, separated by one space. Three exceptions only:

| Exception | Rule |
| :--- | :--- |
| empty block | a block with no statement and no comment is written `{}` on the line of its header (`$fn: f() -> void {}`) |
| chained blocks | `}` is followed on the same line by `$else` or `$elif` (or the bare `else`, `elif`) and the next header, never alone: `} $elif (c) {` |
| closer of an element | the `}` of a block that is an element of a list (a match arm, a block inside an argument list) is followed on the same line by the `,` or the `)` that follows it in the source (`},`, `})`) |

A block that was on one line in the source (`{ $ret a + b; }`) is **always expanded** to several lines.

## 4.4 Semicolons

**Decision (default)**: the formatter writes the Best Practice Style Law of 9.3 of the notation document as a rule. Every simple statement ends with `;`:

| Case | Output |
| :--- | :--- |
| the statement ended at a line end with no `;` | `;` is **inserted** directly after its last token, before a trailing comment |
| the statement already ends with `;` | unchanged |
| two or more `;` in a row, or a `;` alone on a line (an **empty statement**) | removed (an empty statement carries no token that matters) |
| the statement is compound (ends with a block) | no `;` is added; a `;` written after the `}` is removed |
| the statement is a **prefix line**: a decorator (`$@Name ...`) or an attribute (`@name ...`), which stands before the item it decorates | no `;` is inserted and none is removed |
| the statement is a **doc string**: a statement that is one triple-quoted literal in the first position of a body | no `;` is inserted |
| the statement is the last member of a member list (Section 7.3) | follows Section 7.3, not this rule |

The body of a lambda after its `:` is the rest of the logical line (9.3, item 5 of the notation document): its own `;` stay where they are and no `;` is inserted inside it; the statement that contains the lambda gets its `;` after the whole line.

## 4.5 Braces are mandatory

**Decision (default)**, from item 8 of the dangling-else rule of [`../../conventions/conditional,control-and-loops.md`](../../conventions/conditional,control-and-loops.md): the body of `$if`, `$elif`, `$else`, `$while`, `$for`, `$loop` and of the arms of `$match` that is **one statement without braces** gets braces inserted around exactly that statement, and is then written by 4.3. The inserted braces are a permitted edit (Section 11.1). A body that already has braces is not touched.

## 4.6 Control chains

`$if (c) {` ... `} $elif (c) {` ... `} $else {` ... `}` is one statement: the headers of the chain are on the line of the closer of the previous block. If a comment stands between the closer and the next header in the source, the closer stays on its own line, the comment follows on its own lines at the indent of the `$if`, and `$elif` or `$else` begins its own line after it (the chain is still one statement).

---

# 5. Lines, Groups and Continuation

## 5.1 No automatic wrapping

**Decision (default)**: `fmt` has **no column limit**. It never splits a line that was one line, and it never joins lines that were several lines inside a group. Long lines are the business of `vetra lint`. Reason: a width-driven layout is the main source of formatter versions that disagree; this layout needs only the local rules below, so two implementations cannot differ in a search.

## 5.2 Groups that fit on one line of the source

A group whose opening and closing delimiter were on the **same source line** is written on one line, with the spacing of Section 6. A block is never such a group (4.3).

## 5.3 Groups that span lines in the source

A group whose delimiters were on different source lines keeps **every line break that was inside it** (after the opener, after a comma, before or after an operator, before the closer) and drops nothing else. The lines inside are indented as follows:

| Line | Indent |
| :--- | :--- |
| the first line of the statement | the indent of the block (4.1) |
| a later line of the statement | the indent of the block plus **four spaces for each group that is open at the start of the line**, counted from the first line of the statement |
| a line that begins with the closer of a group | the indent of the line on which that group was opened (the closer lines up with its opener's line) |
| a line that begins with a binary operator (the style the EOL rule allows) | as a later line; the operator is followed by one space |

Blank lines inside a group are removed. A comment inside a group stays on its line (Section 9.3). The line break rules apply to `(`, `[` and to literal groups; the line breaks inside a block are the rules of Section 4.

## 5.4 Lines that end with an operator

A line that ends with a binary operator, `,`, `.` or `::` continues the statement (EOL rule). The break is kept, the next line is a later line of the statement (5.3, indent plus four for one open group or, with none open, plus four).

---

# 6. Token Spacing

Between two tokens that are neither separated by a line break (Sections 4 and 5) nor by a comment, `fmt` writes **either no space or exactly one space**, by the first rule of this section that matches the pair `(L, R)`.

## 6.1 Token classes

| Class | Members |
| :--- | :--- |
| ATOM | an identifier, a `$word` or `@word` that is not in KW, a number, a string, a character, `true`, `false` |
| KW | a word of the classes CTL, DECL, BINDKW, STMTKW or BLOCKKW (Appendix A); a keyword is **not an operand end** |
| OPEN | `(` `[` `{` |
| CLOSE | `)` `]` `}` |
| COMMA | `,` |
| SEMI | `;` |
| COLON | `:` |
| PATH | `::` and `.` |
| RANGE | `..` and `..=` |
| ARROW | `->` and `=>` |
| ASSIGN | `<-` and the compound assignment operators (`+=`, `<<&s=`, ...) and `=` |
| HDRCOLON | the second `:` of an `$enum` or `$class` header (`$enum: Name : uint32 {`), where it separates two names; it is spaced like BIN |
| BIN | every other binary operator (arithmetic, comparison, multi-scale comparison, bit, logical, `as`, `in`, `|>`, `||>`) |
| PRE | a prefix operator (`-`, `+`, `!`, `~`, `&`, `*`, `++`, `--` in the prefix scans, `$await` is a KW) |
| POST | a postfix operator (`?` as the try operator, `++` and `--` as statements) |
| TERN | `?` and the matching `:` of a ternary |
| AT | `@` and `$@` |
| CMT | a comment (Section 9) |

## 6.2 Operand end, prefix and binary

A token is an **operand end** when it is an ATOM, a CLOSE, or a POST. An operator character sequence that can be prefix or binary (`-`, `+`, `&`, `*`, `!`, `~`, `++`, `--`) is **binary** when the token before it is an operand end, **PRE** otherwise (after a KW, an OPEN, a COMMA, a BIN, an ASSIGN, a COLON, an ARROW, a TERN, a RANGE, a PRE, the start of a statement). `!` and `~` are always PRE. A `?` is a **TERN** mark when a `:` follows it in the same group before the next `,` or `;` or the closer **and** the token after `?` begins an operand (an ATOM, an OPEN, a PRE); every other `?` is POST. The `:` that closes a TERN mark is TERN.

## 6.3 The rules

Rules are applied in this order. `L` is the token on the left, `R` the one on the right.

| # | Pair | Space |
| :-: | :--- | :-: |
| 0 | `L` and `R` written with no space between them would not scan back to the same two tokens (longest match: `- -x` would become `--x`, `<-` followed by `-`, `*` followed by `/`...) | one |
| 1 | `R` is COMMA, SEMI, `)`, `]`, POST, COLON (not TERN, not HDRCOLON) | none |
| 2 | `L` is OPEN (not `{`), PRE, AT, PATH | none |
| 3 | `R` is PATH | none |
| 4 | `L` or `R` is RANGE, or is a COLON that is directly inside a `[ ]` group (a slice `xs[a:b]`, an array type `Arr[int32:4]`) and not TERN | none |
| 5 | `L` is COLON (not TERN, not inside `[ ]`), COMMA | one |
| 6 | `R` is `(` or `[` and `L` is an ATOM, a CLOSE or a POST (a call, an index, a generic argument list, a parameter list) | none |
| 7 | `R` is `(` and `L` is a KW of class CTL (`$if (`, `$while (`, `$for (`, `$match (`) | one |
| 8 | `R` is `{` (the line rules of Section 4 apply to a block) | one |
| 9 | `L` is the `{` of a literal group and `R` is not its `}`; or `R` is the `}` of a literal group and `L` is not its `{` | one |
| 9b | `L` is the `{` and `R` the `}` of the same empty literal group | none |
| 9c | `L` is the `{` of a **name list** or `R` is its `}`: the brace group of an `$import`, `$export` or `$reexport` statement | none |
| 10 | `L` or `R` is BIN, ASSIGN, ARROW, TERN, HDRCOLON | one |
| 11 | `R` is a PRE | one |
| 12 | `R` is `(` or `[` and `L` is not covered by 6 or 7 (after a BIN, an ASSIGN, a COMMA, a KW, a PRE excluded by rule 2) | one |
| 13 | any other pair | one |

Notes: rule 2 puts no space after a PRE (`-x`, `!x`, `&x`, `*p`); `&mut x` is `&` (PRE), `mut` (KW word, a word follows a PRE with no space, rule 2), then one space before `x` by rule 13. Rule 3 and the first part of rule 1 give `a.b`, `a::b`, `f(x).y`. Rule 6 gives `f(x)`, `xs[i]`, `Result[T, E]`, `$list[uint8]`, `m[a][b]`; a KW before `(` or `[` is not an ATOM, so `$ret (a)` is spaced by rule 12. Rule 8 makes `) {`, `$else {`, `-> T {`, `Name {` and `=> {` one space; rule 9 gives `P { x: 1 }`.

## 6.4 Specific forms

| Form | Canonical |
| :--- | :--- |
| declaration header | `$fn: name(params) -> Type {`, `$struct: Name {`, `$enum: Name : uint32 {`: the colon after the keyword has no space before and one after; the second colon of an `$enum` or `$class` header is HDRCOLON (one space each side) |
| parameter and field | `type name` or `name: Type`, an optional ` <- default` |
| keyed pair | `key: value` in a literal group, in an attribute list and in a `$stmac` header |
| generic arguments | `Name[A, B]` with the rule 6 and the commas of rule 5 |
| decorator and attribute | `$@Name`, `$@Name(args)`, `@name`, `@name(args)` with no space after `$@` (rule 2); each on a line of its own, with no `;` (4.4), immediately before the item it decorates, in source order |
| cast | `x as T` (`as` is BIN) |
| range | `a..b`, `a..=b`, `xs[..]`, `xs[a..]`, `xs[..b]` (rule 4) |
| ternary | `c ? a : b` |
| try | `f(x)?` (POST, rule 1) |
| statement increment | `i++;`, `i--;` (POST) |
| lambda | `$lambda(int32 x): total += x;` (rule 6 for `(`, rule 1 for the colon, rule 5 after it); with a result type `$lambda(int32 x) -> int32: x + 1` |
| compound assignment | `a += b;` one space each side (ASSIGN) |
| labels and loop names | an identifier followed by `:` is written `name: ` by rules 1 and 5 |

---

# 7. Declarations and Member Lists

## 7.1 Headers

A declaration header (`$fn`, `$mtd`, `$struct`, `$enum`, `$union`, `$flags`, `$bitfield`, `$class`, `$trait`, `$impl`, `$type`, `$stmac`, `$dec`, `$extern`, ... the class DECL) is written on one line when it was on one line, and by Section 5.3 when its parameter list, generic list or clause list spans lines. `fmt` never moves a parameter to another line.

## 7.2 Decorators and attributes

A decorator line (`$@Name`, `$@Name(args)`) or an attribute line (`@name(args)`) is a statement of its own and stays so. Several on one source line are put on **one line each**, in order. They are never sorted and never merged.

## 7.3 Member lists

The body of `$struct`, `$union`, `$flags`, `$bitfield`, `$enum`, `$class`, `$trait`, `$impl` and `$stmac` is a block of **members**. Rules:

| Rule | Statement |
| :--- | :--- |
| M-1 | every member begins on a line of its own, whatever the source did (`{ int64 a; int64 b; }` becomes two lines) |
| M-2 | the **separator** (`;` or `,`) that ends a member is kept **as written** and stays at the end of the line of that member; a member that ends with a block (a method, a variant with `{ }`) needs none |
| M-3 | a member that has **no** separator and is followed by another member gets `;` (a field or an attribute) or `,` (a variant of `$enum`) **inserted**: the separator that 15.4 of the notation document requires; the kind is the kind of the other members of the list, `;` when none |
| M-4 | the last member of the list keeps what it had: no separator is inserted after it and none is removed |
| M-5 | a mixture of `;` and `,` is **not** unified (the notation document allows it) |
| M-6 | a member that is a method or function (`$mtd`, `$fn`, `$operator`) is a compound statement: 4.3 and 4.4 apply and a blank line is **not** inserted before it |

## 7.4 Match arms

A `$match` is `$match: expr {` or `$match (expr) {` followed by **arms**, each on its own line (or lines): `pattern => body`. A body that is a block is written by 4.3 and, as an element, followed on the closing line by the `,` of the source if there was one. A body that is one expression stays on the line of its pattern (`A => 1,`). Commas between arms are kept as written; none is inserted or removed.

## 7.5 Struct literals

A literal group (`P { x: 1, y: 2 }`) follows 5.2 or 5.3 and rule 9: one line, with one space inside the braces and `key: value` pairs, or the lines of the source with the indent of 5.3. A `{` that follows a name is a literal group unless BL-1 makes it a block.

---

# 8. Imports and Exports

## 8.1 Import statements

The forms of 2.8 of the imports document are formatted by Section 6 with no other change of their parts: `$import: a::b;`, `$import: a::b as c;`, `$import: a::{x, y as z};`, `$import: a::*;`. A brace group in these statements is a **name list**: written with no space inside the braces (`{a, b}`, rule 9c), on one line unless the source broke it (5.3).

## 8.2 Sorting

**Decision (default)**, from the "sorted `$import` and `$export` entries" of the VDK description:

| Rule | Statement |
| :--- | :--- |
| I-1 | inside a **name list** `{ a, b as c, d }` the entries are sorted by the **bytes of the imported name** (before an `as`), ascending, stable; the alias stays with its name |
| I-2 | a **run** is a maximal sequence of consecutive `$import` statements with no blank line, no comment line and no other statement between them; the statements of a run are sorted by the bytes of the text of their **path** up to the first `{` or ` as ` (so `a::x` before `b::{...}`), ascending, stable |
| I-3 | a comment line that stands directly before an import statement belongs to it and moves with it; a comment that stands between a blank line and nothing separates runs |
| I-4 | a blank line ends a run; `fmt` never merges two imports of one path and never removes one |
| E-1 | the items of an `$export` list are sorted like a name list (I-1), flat or inside each category block; the order of the **categories** is kept |
| E-2 | `$reexport` lists are sorted like name lists |

Sorting is the only reordering `fmt` performs (Section 11.1).

---

# 9. Comments, Docstrings and Literals

## 9.1 Line comments

The text from `#` to the end of the line is kept **byte for byte**, except that trailing spaces and tabs are removed (F-2). The `#` is never moved to another column except by 9.3.

## 9.2 Block comments

A block comment `/? ... ?/` is kept byte for byte, including its line breaks: the lines after its first line are **not re-indented**. A block comment on a line with code is a trailing comment (9.3); a block comment on lines of its own is a leading comment.

## 9.3 Position

| Kind | Source | Canonical |
| :--- | :--- | :--- |
| leading | on lines of their own before a statement | on the lines before the statement, at the indent of the statement; a comment before a `}` that closes a block is written at the indent of the statements of that block |
| trailing | after the last token of a statement on the same line | after the statement (and its `;`), **two spaces**, then the comment |
| inside a group | between two tokens of a group that spans lines | on its own line at the indent of the lines of the group, or after the last token of a line with two spaces |
| dangling | in a block that has no statement, after the last statement before `}`, or after the `{` on its own line | on lines of its own at the indent of the block's statements; an otherwise empty block that has a comment is **not** `{}`: it is `{`, the comment line, `}` |
| shebang or tool line | the first line `#!...` | kept as the first line |
| end of file | after the last statement | on lines of their own at indent 0 |

A comment never changes the statement it belongs to: a comment after an operator at the end of a line stays after that operator (5.4).

## 9.4 Doc strings

A doc string (`'''...'''` or `"""..."""` as the first statement of a body) and every other triple-quoted literal is kept **byte for byte from its first quote to its last quote**, including the lines between. The statement that holds it is placed at the indent of 4.1, so the first line of the literal begins at that indent; the following lines are not touched. A raw prefix and a flavour are part of the literal.

## 9.5 Other literals

Numbers (radix, digits, separators, suffix, exponent, case of hex digits) and strings (quote style, escapes, prefix) and characters are kept **exactly as written**. Text inside the braces of an `f"..."` string is untouched, **including its whitespace** (the VDK description allows whitespace around the expression to change; this specification does not, so that the string is one unit).

---

# 10. Blank Lines

| Rule | Statement |
| :--- | :--- |
| B-1 | between two statements at most **one** blank line is kept; two or more become one |
| B-2 | no blank line directly after a `{` of a block and none directly before its `}`; they are removed |
| B-3 | no blank line is inserted anywhere (the formatter never adds one) |
| B-4 | blank lines between a leading comment and its statement are removed; blank lines between two comments are kept by B-1; a comment that is separated from the statement by a blank line is **not** a leading comment of it |
| B-5 | blank lines inside a group are removed (5.3) |
| B-6 | blank lines at the start of the file are removed; at the end they are removed (F-3) |

---

# 11. What `fmt` Does Not Do

## 11.1 The closed list of edits

`fmt` may change the token sequence in exactly these ways, and in no other:

| Edit | Where |
| :--- | :--- |
| insert `;` | 4.4 |
| delete an empty statement (`;` alone, or a repeated `;`) | 4.4 |
| insert `{` and `}` around a brace-less body | 4.5 |
| insert a member separator | 7.3 M-3 |
| reorder an import or export run, and the entries of a name or export list | Section 8 |

Every other difference between the input and the output is white space, line breaks, blank lines or comment placement.

## 11.2 Not part of the canonical function

| Not done | Reason |
| :--- | :--- |
| rewriting a **deprecated or alias spelling** to the canonical one (`=` for `<-`, a legacy assignment alias, an alias keyword) | the written spelling is part of the module (`0x8B00`), and a rewrite changes tokens; the rewrite is the separate mode `vetra fmt --modernize` (13.3) whose output is **not** an identity-bound text |
| changing the case, the sigil or the spelling of any word | the language is case sensitive; `$if` and `if` stay as written |
| renaming, reordering parameters, fields, members, functions or items other than imports and exports | semantics |
| wrapping or joining lines | 5.1 |
| aligning columns | 4.1 |
| reflowing or re-indenting a comment, a doc string or a literal | Section 9 |
| deleting a comment, a literal or any token | 11.1 |
| any change driven by a configuration file | Section 13 |

---

# 12. The Identity and Its Rules of Change

## 12.1 What the identity names

The identity `vfmt::0:0:0` names **this specification at one point in its history**: the whole of Sections 1 to 11, 14 and Appendix A. It is the text that DCVBF stores in the tool line (a string of `RTX1` segment S3, referenced by `RSRC.fmt`) and that recovery uses to select the printer ([`../dcvbf/4-round-trip-fidelity-levels.md`](../dcvbf/4-round-trip-fidelity-levels.md), [`../dcvbf/17-versioning-and-compatibility.md`](../dcvbf/17-versioning-and-compatibility.md)).

## 12.1b The string

The identity is `vfmt::<major>:<minor>:<patch>`: the tool name `vfmt`, the separator `::`, and three decimal numbers without leading zeros joined by `:`. The first identity is **`vfmt::0:0:0`**. The string is compared **as a whole, byte for byte**; no tool orders or interprets the numbers except by the meaning below. It is stored as one NUL terminated string in `RTX1` segment S3; it contains no NUL, no space and no byte above `0x7E`, and is at most 64 bytes. The number `0` is not a pre-release mark: the rules are frozen from `vfmt::0:0:0` on, and a change takes the next number, never an edit.

| Number | It increases when the output changes in this way |
| :--- | :--- |
| major | a text that was canonical under the old identity is **not canonical** under the new one (some `fmt(fmt(x))` of the old identity changes); minor and patch return to `0` |
| minor | only texts that were **not canonical** change (a rule is added for input that the old rules left undefined or kept as written); every old canonical text stays canonical; patch returns to `0` |
| patch | a defect of this specification is corrected: the old rules contradicted themselves or the suite (for instance an output that was not idempotent); every text that the old rules defined consistently stays as it was |

Several of the three may be needed for one change; the largest class that applies decides which number increases. A change that cannot alter the output of any input does not change the string.

## 12.2 Rules of change

| Rule | Statement |
| :--- | :--- |
| V-1 | one identity, one function: if any input has a different output in two implementations, one of them does not implement the identity |
| V-2 | **any** change of the output for **any** input, however small (a space, a blank line, an order), needs a **new identity**; a change that cannot alter any output (a clearer sentence, an added example that the rules already imply) does not |
| V-3 | a new identity is a new copy of the conformance suite with the old vectors changed where the output changed; the old identity and its suite stay available |
| V-4 | the closed word classes of Appendix A are part of the identity: a keyword added to the language that changes how a pair is spaced takes a new identity |
| V-5 | an implementation may implement several identities; `--ident=<id>` selects one (13.2); asking for one that is not installed is `ERR_DCV_FORMATTER_MISMATCH` (error 7696) |
| V-6 | the string is a **name**: no hash of the code, no secret; its meaning is "the rules of this version" and the class of change that Section 12.1b gives its numbers |

## 12.3 The identity and the fidelity levels

A module claims the round-trip level `canonical` when the recovery, running the formatter named by the tool line on the recovered tree, reproduces `canon_sha256`. The level `byte_identical` adds the layout script. Both rely on V-1 and V-2.

---

# 13. Command Behaviour

## 13.1 Options

Unchanged from [`9-documentation-formatting-and-lint-tools.md`](9-documentation-formatting-and-lint-tools.md) Section 3: `vetra fmt [--check] [--write] [--stdin] [--emit=files|stdout|diff] [--config=<path>] [--files=<glob>...]`.

| Option | Behaviour |
| :--- | :--- |
| `--check` | prints a unified diff and exits `9` if any file would change; `0` if none would; `1` if a file is refused (2.4) |
| `--write` | rewrites the files; refuses a dirty tree without `--allow-dirty` |
| `--stdin` | reads one file from standard input and writes its canonical text to standard output |
| `--emit` | `files` (default with `--write`), `stdout` (the canonical text of each file, the default without `--check` and `--write`), `diff` (a unified diff of each file that would change, 3 lines of context, `--- a/<path>` and `+++ b/<path>`; the exit status is as for `--check`) |
| `--config` | read the configuration file for the **non-canonical** keys only (13.3); a key that would change the canonical text (every `fmt.` key except `fmt.indent: 4`) is an error, exit `1` |
| `--files=<path>` | names a file (the same as a plain argument); glob patterns are expanded by the caller (the shell or the launcher), the formatter reads no directories |

## 13.2 Identity options

| Option | Behaviour |
| :--- | :--- |
| `--print-ident` | prints the identity of the formatter that would run, on one line, and exits `0` |
| `--ident=<fmt_ident>` | runs that identity (`--ident=vfmt::0:0:0`); if it is not installed, exits with `ERR_DCV_FORMATTER_MISMATCH` |
| `--json` | one JSON line per file: `{"file":"<path>","fmt_ident":"vfmt::0:0:0","status":"unchanged|changed|refused|unreadable"}`; with `--json` the human messages and the diff are not printed |

## 13.3 Configuration and the modes outside the identity

`fmt.indent` must stay `4` for the canonical gate and has no other legal value for an identity-bound output ([`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) key `fmt.indent`). No other key changes the canonical text. `--modernize` rewrites deprecated and alias spellings (Section 11.2) and is **never** used by the compiler or by recovery; a file written with it is canonical text of the identity again only after a second `fmt` without it.

## 13.4 Exit statuses

As in Section 17 of the tools document: `fmt --check`: `0`, `9`, and `1` for a file that is refused; `fmt --write`: `0`, `1`.

---

# 14. The Conformance Suite

The suite has two parts. **Part A** is the list of vectors below: every implementation must print exactly the canonical text for each source. **Part B** is the set of properties of Section 1 (idempotence, token preservation by 11.1, comment preservation, layout only), checked on every vector and on a fuzz corpus (the sources of `vetra/`, `tests/` and mutations of them), both before the identity is frozen and after.

All vectors end with one `LF`.

**V1.** one-line function.

```
$fn: add(int64 a, int64 b) -> int64 { $ret a + b; }
```

```
$fn: add(int64 a, int64 b) -> int64 {
    $ret a + b;
}
```

**V2.** spacing, missing semicolon, trailing comment, one-line block.

```
$var:int64 x<-f( 1,2 )  # note
$if (x>1) {x <- x*2;}
```

```
$var: int64 x <- f(1, 2);  # note
$if (x > 1) {
    x <- x * 2;
}
```

**V3.** blank lines, comments, indentation (source indents by two, three blank lines).

```
# header



$fn: main() -> int64 {
  $var: int64 s <- 0;
  s += 3; /? c ?/
  $ret s;
}
```

```
# header

$fn: main() -> int64 {
    $var: int64 s <- 0;
    s += 3;  /? c ?/
    $ret s;
}
```

**V4.** prefix and binary operators.

```
$var:int64 y<- - x+ -z*!w;
```

```
$var: int64 y <- -x + -z * !w;
```

**V5.** control chain.

```
$if (a) { f(); } $elif (b) { g(); } $else { h(); }
```

```
$if (a) {
    f();
} $elif (b) {
    g();
} $else {
    h();
}
```

**V6.** brace insertion.

```
$if (x) $ret 1;
```

```
$if (x) {
    $ret 1;
}
```

**V7.** continuation inside a group (breaks kept, indent plus four).

```
$var: int64 r <- f(a,
b,
        c);
```

```
$var: int64 r <- f(a,
    b,
    c);
```

**V8.** closer on its own line (already canonical, must not change).

```
$var: $list[uint8] t <- [
    1, 2,
    3
];
```

```
$var: $list[uint8] t <- [
    1, 2,
    3
];
```

**V9.** struct body split, separators kept.

```
$struct: P { int64 x; int64 y; }
```

```
$struct: P {
    int64 x;
    int64 y;
}
```

**V10.** enum variants split, `,` kept, the last member left as it is (M-1, M-2, M-4).

```
$enum: Tok { A = 1, B, C(int64) }
```

```
$enum: Tok {
    A = 1,
    B,
    C(int64)
}
```

**V10b.** a missing separator at a line end is inserted (M-3).

```
$enum: Tok {
    A = 1,
    B
    C(int64)
}
```

```
$enum: Tok {
    A = 1,
    B,
    C(int64)
}
```

**V11.** imports sorted, runs and name lists.

```
$import: b::{z, a as q, m};
$import: a::x;
```

```
$import: a::x;
$import: b::{a as q, m, z};
```

**V12.** a blank line ends a run (nothing moves across it).

```
$import: z::a;

$import: b::c;
```

```
$import: z::a;

$import: b::c;
```

**V13.** match arms, block bodies, commas kept.

```
$match: v { A => { f(); }, B => { g(); } }
```

```
$match: v {
    A => {
        f();
    },
    B => {
        g();
    }
}
```

**V14.** struct literal: inline, inner spaces, `key: value`.

```
$var: P p <- P {x:1,y:2};
```

```
$var: P p <- P { x: 1, y: 2 };
```

**V15.** doc string kept byte for byte, statement at the indent.

```
$fn: f() -> int64 {
'''
  Doc.
'''
$ret 1;
}
```

```
$fn: f() -> int64 {
    '''
  Doc.
'''
    $ret 1;
}
```

**V16.** blank lines: collapsed, none after `{` or before `}`.

```
$fn: f() -> void {

    a();



    b();

}
```

```
$fn: f() -> void {
    a();

    b();
}
```

**V17.** byte order mark and `CRLF` (the source is `EF BB BF`, then the text with `0D 0A` line ends).

```
$fn: f() -> void {}
```

```
$fn: f() -> void {}
```

(the output has no mark and `0A` ends; the vector's source bytes are `EF BB BF 24 66 6E 3A 20 66 28 29 20 2D 3E 20 76 6F 69 64 20 7B 7D 0D 0A`.)

**V18.** several statements on one line.

```
a(); b(); c();
```

```
a();
b();
c();
```

**V19.** postfix, cast, index, range.

```
$var: int64 n <- xs[i+1]as int64;
r<-f(x)?;
s<-xs[ 1 ..];
```

```
$var: int64 n <- xs[i + 1] as int64;
r <- f(x)?;
s <- xs[1..];
```

**V20.** decorator and attribute lines.

```
@inline
$@ Count
$fn: f() -> void {}
```

```
@inline
$@Count
$fn: f() -> void {}
```

**V21.** ternary and try on one line.

```
x<-c?a:b;
y<-g(z)?;
```

```
x <- c ? a : b;
y <- g(z)?;
```

**V22.** a comment inside a group and a trailing comment after an operator.

```
$var: int64 v <- f(a,  # first
    b) +
    c;
```

```
$var: int64 v <- f(a,  # first
    b) +
    c;
```

**V23.** empty block with a comment is not `{}`.

```
$fn: f() -> void { # nothing yet
}
```

```
$fn: f() -> void {
    # nothing yet
}
```

**V24.** lambda keeps its own semicolons; the statement gets its own.

```
$var: int64 total <- 0;
xs.each($lambda(int32 x): total += x; total += 1)
```

```
$var: int64 total <- 0;
xs.each($lambda(int32 x): total += x; total += 1);
```

**V25.** a colon inside square brackets has no spaces (slice, array type).

```
s<-xs[a : b];
$var: Arr[int32 : 4] v;
```

```
s <- xs[a:b];
$var: Arr[int32:4] v;
```

**V26.** a comment between the `}` and the `$else` of a chain (4.6).

```
$if (a) {
    f();
}
# note
$else {
    g();
}
```

```
$if (a) {
    f();
}
# note
$else {
    g();
}
```

**V27.** `$else $if` is an `$else` with a brace-less body that is a control statement: the body holds the rest of the chain (4.5).

```
$if (a) { f(); }
$else $if (b) { g(); }
$else { h(); }
```

```
$if (a) {
    f();
} $else {
    $if (b) {
        g();
    } $else {
        h();
    }
}
```

**V28.** a tab and trailing spaces.

```
$fn: f() -> void {
	a();   
}
```

```
$fn: f() -> void {
    a();
}
```

---

# 15. Relation to `compl-tree/1`

`compl-tree/1` is the formatter that the reference compiler (`compl`) freezes for the **source tree** it emits with `--emit-tree` ([`../dcvbf/26-compl-implementation-decisions.md`](../dcvbf/26-compl-implementation-decisions.md) Section 5). It prints any tree and **preserves** the written semicolon, the written line structure inside groups and the written separators; it is therefore not an idempotent source formatter. This specification differs from it as follows, and an implementation of this specification in `compl` is a new identity next to `compl-tree/1`, never a change of it (rule V-2):

| Matter | `compl-tree/1` | this specification |
| :--- | :--- | :--- |
| semicolon | kept as written (the flag `0x8B0C`) | inserted on every simple statement (4.4) |
| brace-less bodies | not possible in the tree | braces inserted (4.5) |
| unary operators | one space between any two tokens | `-x`, `!x`, `&x`, `*p` (6.2) |
| group line breaks | one statement per line, groups flat | the breaks of the source kept, indent plus four (5.3) |
| struct literals | printed as blocks | inline literal groups (7.5) |
| blank lines | as many as written | at most one, none after `{`, before `}` (Section 10) |
| imports | order as written | sorted runs and name lists (Section 8) |
| member separators | as written | as written, plus an inserted separator (7.3) |
| empty block | `{`, `}` on two lines | `{}` (4.3) |
| trailing comment | two spaces | two spaces (same) |

Modules emitted before this identity exists keep the tool line `compl-tree/1` and recover with that printer; nothing in this specification changes their recovery.

---

# 16. Decisions to Confirm

Every row is a **Decision (default)** taken in this file because the conventions leave it open. The owner can overrule any row; a change before the identity is chosen costs nothing.

| # | Decision | Where | Alternative |
| :-: | :--- | :--- | :--- |
| 1 | no column limit and no automatic wrapping | 5.1 | a limit (for example 100) with a deterministic breaking algorithm |
| 2 | `;` inserted on every simple statement | 4.4 | keep as written |
| 3 | braces inserted around a brace-less body | 4.5 | refuse such a file |
| 4 | member and arm separators kept as written, a missing member separator inserted | 7.3, 7.4 | always `;` for fields and `,` for variants, always `,` after an arm |
| 5 | blank lines: at most one everywhere | Section 10 | two allowed at the top level |
| 6 | `{}` for an empty block | 4.3 | always two lines |
| 7 | imports sorted by path bytes, name lists by name bytes, runs end at a blank line; assumes the order of imports carries no meaning | Section 8 | sort only name lists, or no sorting |
| 8 | spelling rewrites are outside the identity (`--modernize`) | 11.2 | rewrite in the canonical function (loses the written spelling of the tree) |
| 9 | `f"..."` strings untouched, including inner whitespace | 9.5 | normalise the whitespace around the expression |
| 10 | block comments kept byte for byte, not re-indented | 9.2 | re-indent the lines to the statement |
| 11 | a brace group is a block by BL-1, otherwise a literal group | 2.3 | the parser decides (needs an AST) |
| 12 | tabs never appear in the output; no tab option | F-2 | a tab option (not canonical) |

---

# 17. Cross-Links

| Document | Relation |
| :--- | :--- |
| [`9-documentation-formatting-and-lint-tools.md`](9-documentation-formatting-and-lint-tools.md) Sections 3 and 17 | the command; this file replaces its "formatter style rules beyond the table" |
| [`../dcvbf/4-round-trip-fidelity-levels.md`](../dcvbf/4-round-trip-fidelity-levels.md) | the levels that need the identity |
| [`../dcvbf/17-versioning-and-compatibility.md`](../dcvbf/17-versioning-and-compatibility.md) | where the identity is stored |
| [`../dcvbf/19-status-licensing-and-pending-conventions.md`](../dcvbf/19-status-licensing-and-pending-conventions.md) | R14-DCV2-04, R10-DCV-02 |
| [`../dcvbf/26-compl-implementation-decisions.md`](../dcvbf/26-compl-implementation-decisions.md) | `compl-tree/1` |
| [`../../conventions/constants,notations-and-operators.md`](../../conventions/constants,notations-and-operators.md) | EOL rule (9.3), docstrings (9.2), member separators (15.4), operator table (14.1) |
| [`../../conventions/conditional,control-and-loops.md`](../../conventions/conditional,control-and-loops.md) | mandatory braces |
| [`../../conventions/imports-and-exports.md`](../../conventions/imports-and-exports.md) | import and export grammar |

---

# Appendix A: The Closed Word Classes

These lists are part of the identity (V-4). A word is in a class by its **registry construct code**, so the sigiled and the bare spelling of a word (`$if`, `if`) are in the same class.

| Class | Members |
| :--- | :--- |
| CTL (a header with a parenthesised condition, one space before `(`) | `$if`, `$elif`, `$while`, `$for`, `$match`, `$switch`, `$catch` |
| BLOCKKW (a word that is directly followed by a block) | `$else`, `$loop`, `$unsafe`, `$comptime`, `$try`, `$finally`, `$defer` |
| MODIFIER (a word before the declaration word of a statement; it is skipped when the first word of the statement is looked for, together with the argument list that directly follows `$pub` or `$priv`) | `$async`, `$pub`, `$priv` |
| STMTKW (words that are followed by an operand and are never an operand end) | `$ret`, `$yld`, `$yield`, `$await`, `$throw`, `$spawn`, `$in`, `mut`; `$break` and `$continue` end a statement alone and are ATOMs for spacing |
| DECL (a declaration that has a body) | `$fn`, `$mtd`, `$method`, `$operator`, `$struct`, `$enum`, `$union`, `$flags`, `$bitfield`, `$class`, `$cls`, `$trait`, `$impl`, `$stmac`, `$dec`, `$extern` |
| BINDKW (a statement word whose brace groups are literal groups) | `$var`, `$val`, `$const`, `$static`, `$type`, `$alias`, `$newtype`, `$import`, `$export`, `$reexport`, `$module`, `$lang` |
| function-like words (no space before `(`) | `$lambda`, `$sizeof`, `$cslf` and every identifier and `$word` not listed above |

A word that is not in any class above is an ATOM for the rules of Section 6. The member lists of the classes are added to only by a new identity.
