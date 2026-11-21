# Interactive shell module: status per section of std-interactive-shell-library.md

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 cmd | subset | parseline, onecmd dispatch, default text, do_help, print_topics, columnize, completenames; `loops`: `sh_cmdloop` (intro, prompt, empty line repeats the last command, EOF, unknown syntax text, builtin help) over a `ShReader` on a descriptor; `$dec` command registration and `precmd`/`postcmd` hooks not built |
| 3 code | subset | console push buffer and prompts; `sh_interact` loop over a descriptor with the evaluator registered through `hooks` (`sh_set_evaluator`, `sh_run_code`); the language has no evaluator of its own, so without a registered one `sh_run_code` answers SH_E_NO_EVALUATOR |
| 4 codeop | subset | completeness by brackets, strings, trailing backslash and indented blocks (a block needs its closing blank line); real compile needs lang_services parser (blocked there) |
| 5 readline history | done | add, get, remove, replace, clear, length, text read and write; `history_files`: `sh_read_history_file`, `sh_write_history_file`, `sh_append_history_file`, `sh_read_init_file` |
| 5 readline editor | subset | emacs commands (fourteen), binding text parser, completion bounds; `terminal_control`: `sh_raw_enter/leave` (termios, tested on a pseudo terminal), `sh_redisplay`; `hooks`: startup, pre_input, completer, display hooks as registered callbacks; vi mode and key map dispatch not built |
| 6 rlcompleter | subset | name table matching, hidden names rule, attr split, postfix; no evaluation of `obj.attr` members |
| 7 error band | subset | numbers PENDING in the doc; 14660..14669 taken here (the not-implemented code was removed with its stubs) |
| tests | later | columnize width edge cases, binding syntax variants, history trimming, console blocks, vi mode |
