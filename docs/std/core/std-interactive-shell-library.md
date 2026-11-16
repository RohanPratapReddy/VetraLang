# INTERACTIVE SHELL LIBRARY SPECIFICATION ($std::interactive_shell)

- **NOTE**: Covers the public variables, functions and classes of Python `cmd`, `code`, `codeop`, `readline` and `rlcompleter`. Conventions follow `$xxx`; identifiers are snake_case without digits or hyphens.
- **NOTE (execution classes)**: line compilation, completion and history bookkeeping are `COMPUTE`; reading a line and `cmdloop`/`interact` are `ASYNC` (park the `$routine` on the tty or stream); nothing blocks an OS thread.

## 1. Purpose and dependencies

Line-oriented command interpreters, a read-eval-print console and the line-editing layer beneath them. Python's `readline` is the GNU readline binding; Vetra provides a native line editor (`LineEditor`) with the same function surface, no GNU readline dependency.

| Depends on | Used for |
| :--- | :--- |
| `std-io-library.md`, `std-streams-library.md` | `TextIO` stdin/stdout, raw tty reads |
| `unix_services` (termios, tty; planned) | raw mode, window size, signals |
| `std-cli-args-library.md` | arguments inside commands (`parse_line` helper) |
| `std-debug-library.md` | REPL command map (`Cmd` is the base of the debug REPL) |
| `std-fs-library.md` | history files |
| `lang_services` (planned) | `compile_command` front end for `code`/`codeop`; the Vetra expression compiler is the engine |
| `std-diagnostics-library.md` | traceback display in consoles |
| `std-strings-and-format-library.md` | prompts, text layout |

## 2. `cmd`

### 2.1 Variables

| Python | Vetra | Type | Notes |
| :--- | :--- | :--- | :--- |
| `PROMPT` | `PROMPT` | `str` = `"(Cmd) "` | |
| `IDENTCHARS` | `IDENTCHARS` | `str` | ASCII letters, digits, `_` |
| `Cmd.prompt`, `identchars`, `ruler`, `lastcmd`, `intro`, `doc_leader`, `doc_header`, `misc_header`, `undoc_header`, `nohelp`, `use_rawinput`, `stdin`, `stdout`, `cmdqueue`, `completekey`, `completion_matches` | same snake_case attribute names | `ruler` default `"="`, `nohelp` default `"*** No help on %s"`, `doc_header` `"Documented commands (type help <topic>):"`, `misc_header` `"Miscellaneous help topics:"`, `undoc_header` `"Undocumented commands:"`, `use_rawinput` true |

### 2.2 `Cmd` class (`$cls`)

`Cmd(completekey='tab', stdin=None, stdout=None)`.

| Method | Signature | Notes |
| :--- | :--- | :--- |
| `cmdloop` | `(Option[str] intro) -> $handle[Result[$void, ShellError]]` | prints intro, `preloop`, loop of `precmd`, `onecmd`, `postcmd`, `postloop`; EOF maps to command `EOF` |
| `onecmd` | `(str line) -> Result[bool, ShellError]` | dispatches `do_<name>`; returns true to stop |
| `emptyline` | `() -> bool` | repeats `lastcmd` by default |
| `default` | `(str line) -> $void` | prints `*** Unknown syntax: <line>` |
| `completedefault` | `(str text, str line, uint32 begidx, uint32 endidx) -> str[]` | default empty |
| `completenames` | `(str text, Option[str] ignored) -> str[]` | |
| `complete` | `(str text, uint32 state) -> Option[str]` | readline hook |
| `get_names` | `() -> str[]` | all method names of the instance type |
| `complete_help` | `(str text, ...) -> str[]` | |
| `do_help` | `(str arg) -> Option[bool]` | uses `help_<topic>` or the `do_<topic>` doc string |
| `print_topics` | `(str header, str[] cmds, uint32 cmdlen, uint32 maxcol) -> $void` | |
| `columnize` | `(str[] list, uint32 displaywidth) -> $void` | `<empty>` for empty list |
| `parseline` | `(str line) -> (Option[str] cmd, Option[str] arg, str line)` | `?` is `help`, `!` is `shell` |
| `precmd`, `postcmd`, `preloop`, `postloop` | hooks | `precmd(str line) -> str`, `postcmd(bool stop, str line) -> bool` |
| `do_<name>`, `help_<name>`, `complete_<name>` | dispatch by name: Vetra registers command tables with `$dec: "command"`, `"help_topic"`, `"completer"` instead of name reflection; the `do_`/`help_`/`complete_` naming is kept as an alias when a type declares such methods | decision: no string-prefix reflection at runtime; a compile-time table is generated |

`Cmd.use_rawinput` false reads through `stdin.readline`; true uses the line editor with `completekey`.

## 3. `code`

### 3.1 Functions

| Python | Vetra | Signature |
| :--- | :--- | :--- |
| `interact(banner=None, readfunc=None, local=None, exitmsg=None)` | `interact` | `(Option[str] banner, Option[ReadFn] readfunc, Option[Map[str, Any]] local, Option[str] exitmsg) -> $handle[Result[$void, ShellError]]` |
| `compile_command(source, filename="<input>", symbol="single")` | re-exported from `codeop` as `compile_command` | `(str source, str filename, str symbol) -> Result[Option[CodeObject], ShellError]` |

### 3.2 Classes

| Class | Members |
| :--- | :--- |
| `InteractiveInterpreter(locals=None)` | `locals` (`Map[str, Any]`), `compile` (`CommandCompiler`); `runsource(source, filename="<input>", symbol="single") -> bool` (true means more input is needed), `runcode(code) -> $void`, `showsyntaxerror(filename=None, *, source="") -> $void`, `showtraceback() -> $void`, `write(data) -> $void` (default stderr) |
| `InteractiveConsole(locals=None, filename="<console>", *, local_exit=False)` | derives interpreter; `filename`, `buffer` (`str[]`), `local_exit`, `resetbuffer` -> `reset_buffer()`, `interact(banner=None, exitmsg=None)`, `push(line, filename=None, _symbol="single") -> bool`, `raw_input(prompt="") -> Result[str, ShellError]` (EOF is `ERR_SHELL_EOF`) |
| `sys.ps1`, `sys.ps2` | `PROMPT_PRIMARY` (`">>> "`), `PROMPT_CONTINUATION` (`"... "`) | constants on the console |
| `InteractiveConsole.interact` banner default | `"Vetra <version> on <platform>\nType ... "` | |

`local_exit` true makes `exit()` end the console only. Decision: `runcode` evaluates through the Vetra evaluator interface of `lang_services`; until that exists it returns `ERR_SHELL_NO_EVALUATOR` while `compile`, `push`, `buffer` handling and prompts work.

## 4. `codeop`

| Python | Vetra | Signature | Notes |
| :--- | :--- | :--- | :--- |
| `PyCF_DONT_IMPLY_DEDENT` (0x200) | `CF_DONT_IMPLY_DEDENT` | `uint32` | |
| `PyCF_ALLOW_INCOMPLETE_INPUT` (0x4000) | `CF_ALLOW_INCOMPLETE_INPUT` | `uint32` | |
| `_features`, `_maybe_compile`, `_is_syntax_error`... | internal | | |
| `compile_command(source, filename="<input>", symbol="single")` | `compile_command` | `(str source, str filename, str symbol) -> Result[Option[CodeObject], ShellError]` | `Ok(None)` incomplete input; `Err(ERR_SHELL_SYNTAX)` invalid |
| `Compile` | `Compile` `$cls` | `flags (uint32)`; `$call(str source, str filename, str symbol) -> Result[CodeObject, ShellError]`; picks up `__future__` features (`future_typing_annotations`) |
| `CommandCompiler` | `CommandCompiler` `$cls` | `compiler (Compile)`; `$call(str source, str filename, str symbol) -> Result[Option[CodeObject], ShellError]`; incomplete if compile with source, source+`\n`, source+`\n\n` give the same error type and message |

## 5. `readline` (module functions; backed by `LineEditor`)

| Python | Vetra | Signature | Notes |
| :--- | :--- | :--- | :--- |
| `parse_and_bind(string)` | `parse_and_bind` | `(str binding) -> Result[$void, ShellError]` | inputrc syntax subset: `key: function`, `set var value`, `"seq": function`, `$if`, `$endif` |
| `read_init_file([filename])` | `read_init_file` | `(Option[str] filename) -> Result[$void, ShellError]` | default `~/.inputrc` |
| `get_line_buffer()` | `get_line_buffer` | `() -> str` | |
| `insert_text(string)` | `insert_text` | `(str s) -> $void` | |
| `redisplay()` | `redisplay` | `() -> $void` | |
| `read_history_file([filename])` | `read_history_file` | `(Option[str] filename) -> $handle[Result[$void, ShellError]]` | default `~/.vetra_history` |
| `write_history_file([filename])` | `write_history_file` | same | atomic rename |
| `append_history_file(nelements[, filename])` | `append_history_file` | `(uint32 n, Option[str] filename) -> $handle[...]` | |
| `get_history_length()` | `get_history_length` | `() -> int32` | -1 unlimited |
| `set_history_length(length)` | `set_history_length` | `(int32 n) -> $void` | |
| `clear_history()` | `clear_history` | `() -> $void` | |
| `get_current_history_length()` | `get_current_history_length` | `() -> uint32` | |
| `get_history_item(index)` | `get_history_item` | `(uint32 index) -> Option[str]` | 1 based |
| `remove_history_item(pos)` | `remove_history_item` | `(uint32 pos) -> Result[$void, ShellError]` | `ERR_SHELL_BAD_INDEX` |
| `replace_history_item(pos, line)` | `replace_history_item` | `(uint32 pos, str line) -> Result[$void, ShellError]` | |
| `add_history(line)` | `add_history` | `(str line) -> $void` | |
| `set_auto_history(enabled)` | `set_auto_history` | `(bool enabled) -> $void` | |
| `set_startup_hook([function])` | `set_startup_hook` | `(Option[$fn() -> $void] f) -> $void` | |
| `set_pre_input_hook([function])` | `set_pre_input_hook` | same | |
| `set_completer([function])` | `set_completer` | `(Option[CompleterFn] f) -> $void` | `CompleterFn = $fn(str text, uint32 state) -> Option[str]` |
| `get_completer()` | `get_completer` | `() -> Option[CompleterFn]` | |
| `get_completion_type()` | `get_completion_type` | `() -> uint8` | |
| `get_begidx()` / `get_endidx()` | `get_begidx` / `get_endidx` | `() -> uint32` | |
| `set_completer_delims(string)` | `set_completer_delims` | `(str s) -> $void` | default `" \t\n`~!@#$%^&*()-=+[{]}\\|;:'\",<>/?"` |
| `get_completer_delims()` | `get_completer_delims` | `() -> str` | |
| `set_completion_display_matches_hook([function])` | `set_completion_display_matches_hook` | `(Option[$fn(str substitution, str[] matches, uint32 longest) -> $void] f) -> $void` | |
| `backend` (3.13) | `backend` | `str` = `"vetra"` | |
| `__doc__` `_READLINE_VERSION`, `_READLINE_RUNTIME_VERSION`, `_READLINE_LIBRARY_VERSION` | `READLINE_VERSION` (`uint32`), `READLINE_LIBRARY_VERSION` (`str`) | |

`LineEditor` (`$cls`, Vetra addition) holds the buffer, cursor, kill ring, history, key map (emacs by default, vi mode through `set editing-mode vi`), and exposes `read_line(prompt) -> $handle[Result[str, ShellError]]`. Binding function names: `accept-line`, `beginning-of-line`, `end-of-line`, `forward-char`, `backward-char`, `forward-word`, `backward-word`, `previous-history`, `next-history`, `reverse-search-history`, `forward-search-history`, `delete-char`, `backward-delete-char`, `kill-line`, `unix-line-discard`, `kill-word`, `backward-kill-word`, `yank`, `yank-pop`, `transpose-chars`, `upcase-word`, `downcase-word`, `capitalize-word`, `complete`, `possible-completions`, `clear-screen`, `undo`, `self-insert` (binding names are strings in the inputrc and are data, not identifiers).

Decision: GNU readline library, the `rl_*` C symbols and Python's `libedit` variants are not bound; `readline.backend` reports `"vetra"`. Terminal capabilities come from `termios`/`curses` terminfo; without a tty the editor degrades to plain line reads.

## 6. `rlcompleter`

| Python | Vetra | Signature | Notes |
| :--- | :--- | :--- | :--- |
| `__all__ = ["Completer"]` | `Completer` | | |
| `Completer(namespace=None)` | `Completer` `$cls` | attributes `use_main_ns` (bool), `namespace`, `matches`; | |
| `Completer.complete(text, state)` | `complete` | `(str text, uint32 state) -> Option[str]` | at line start with empty text inserts a tab; otherwise name or attribute completion |
| `Completer.global_matches(text)` | `global_matches` | `(str text) -> str[]` | keywords plus names in scope |
| `Completer.attr_matches(text)` | `attr_matches` | `(str text) -> str[]` | `obj.attr`; walks the public member table of a value, never evaluates call expressions (decision: only dotted names of plain values are resolved) |
| `_callable_postfix(val, word)` | `callable_postfix` | `(Any val, str word) -> str` | appends `(` for callables |
| `condition for dunder` | members beginning with `$` or `_` shown only when the prefix does |
| auto-registration with readline | `install_completer()` | `() -> $void` | |

## 7. Error band and names

Band `E14660..E14679` (**PENDING**; request `R13-SHELL-01`). `ShellError : uint16`:

| Name | Number | Meaning |
| :--- | :--- | :--- |
| `ERR_SHELL_EOF` | PENDING | end of input |
| `ERR_SHELL_SYNTAX` | PENDING | `compile_command` rejected source |
| `ERR_SHELL_INCOMPLETE` | PENDING | strict mode: more input needed |
| `ERR_SHELL_NO_EVALUATOR` | PENDING | `runcode` without evaluator |
| `ERR_SHELL_BAD_INDEX` | PENDING | history index out of range |
| `ERR_SHELL_BAD_BINDING` | PENDING | `parse_and_bind` syntax |
| `ERR_SHELL_HISTORY_IO` | PENDING | history file read or write failure |
| `ERR_SHELL_NO_TTY` | PENDING | raw mode requested without a terminal |
| `ERR_SHELL_UNKNOWN_COMMAND` | PENDING | strict `onecmd` mode |
| `ERR_SHELL_INTERRUPTED` | PENDING | `KeyboardInterrupt` equivalent (SIGINT) at the prompt |

## 8. Decisions

| Item | Decision |
| :--- | :--- |
| Name-prefix reflection (`do_x`) | compile-time command tables generated from `$dec`; alias form kept |
| `code` evaluation | needs the evaluator of `lang_services`; stub error until then |
| `readline` (GNU or libedit) | native editor, same function surface |
| Windows | `readline` functions work on the console API; `pyreadline`-style behaviors not provided |
| `interact` `sys.excepthook` use | not used; `showtraceback` calls `diagnostics.print_exception` |

## 9. Examples

```vetra
$import: $std::interactive_shell;
$cls: Greeter : Cmd {
    $fn:"do_hello"($mut self, str arg) -> bool { $self.stdout.write_line("hello " + arg); $ret false; }
    $fn:"do_quit"($mut self, str arg) -> bool { $ret true; }
}
```

```vetra
$var: Option[CodeObject] c <- compile_command("if x:", "<input>", "single")?;   # None: needs more input
```

## 10. Test list

| Area | Cases |
| :--- | :--- |
| `Cmd` | `onecmd` dispatch, `parseline` for `?` and `!`, `emptyline` repeat, `default`, hooks order, help listing with `columnize` and headers, completion of names and arguments, `cmdqueue`, EOF |
| `codeop` | complete, incomplete and invalid sources for each `symbol` (`single`, `eval`, `exec`), flags, `Compile` future features |
| `code` | `push` buffering, `reset_buffer`, `runsource` return, `showsyntaxerror` text, `local_exit` |
| `readline` | buffer insert and read, history add/get/remove/replace/length/clear and file round trip, auto history, hooks called, delims, binding parse errors, vi and emacs key maps, display hook |
| `rlcompleter` | global and attribute completion, callable postfix, tab at empty line, namespace switch |
| errors | each `ERR_SHELL_*`; pty-driven test for raw mode, skipped without a pty |
