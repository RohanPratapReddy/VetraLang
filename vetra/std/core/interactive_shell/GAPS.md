# Interactive shell module: status per section of std-interactive-shell-library.md

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 cmd | subset | parseline, onecmd dispatch, default text, do_help, print_topics, columnize, completenames; the `cmdloop` driver, hooks and `$dec` command registration blocked |
| 3 code | subset | console push buffer and prompts; `runcode` answers SH_E_NO_EVALUATOR, `interact` stub |
| 4 codeop | subset | completeness by brackets, strings, trailing backslash; real compile needs lang_services |
| 5 readline history | subset | add, get, remove, replace (position moves when the length differs), clear, length, text read and write; file io stubs |
| 5 readline editor | subset | emacs commands (fourteen), binding text parser, completion bounds; vi mode, key map dispatch, terminal raw mode blocked |
| 6 rlcompleter | subset | name table matching, hidden names rule, attr split, postfix; no evaluation of `obj.attr` members |
| 7 error band | subset | numbers PENDING in the doc; 14660..14670 taken here |
| tests | later | columnize width edge cases, binding syntax variants, history trimming, console blocks, vi mode |
