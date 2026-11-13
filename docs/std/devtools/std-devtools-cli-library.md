# STANDARD COMMAND LINE INTERFACE (CLI) DEVELOPMENT TOOLS LIBRARY ($std::devtools::cli)

- **NOTE**: This specification defines **`$std::devtools::cli`** (a member module of the [`std-devtools`](std-devtools-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.devtools.cli" get .`).
- **NOTE**: Provides exhaustive Command Line Interface tooling: declarative `$@Cli` / `$@Command` / `$@Arg` / `$@Subcommand` derive decorators & runtime `CommandBuilder` parser, POSIX short/GNU long/negatable/variadic flags, nested subcommands & `ArgGroup` constraints, Damerau–Levenshtein typo suggestions, layered `CLI > Env > LocalConfig > UserConfig > Default` config precedence, auto-wrapped `--help` + `roff`/`mdoc` Manpage + Markdown docs generators, native shell completions (`bash`, `zsh`, `fish`, `powershell`, `nushell`, `elvish`), `NO_COLOR`/TTY/CI detection, rich ANSI `Table` / `Tree` / `$tc`-backed `MultiProgress` / `Spinner` / Myers `DiffPrinter` / `Pager`, interactive Prompts (`Input`, `Password`, `Confirm`, `Select`, `MultiSelect`, `FuzzySelect`, `Editor`), full `ReplEditor` (Vi/Emacs, persistent history, live syntax highlighting), and standardized `sysexits` + dual `--format json|yaml|table` reporting.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.
- **NOTE (round 2, execution model)**: Parsing, help/man/completion rendering, table/tree/diff formatting, `TerminalEnv::detect` and `ProgressBar::inc` are `COMPUTE` (pure or one atomic update; never park). Everything that waits for a human or the OS is `ASYNC` and returns `$handle[Result[T, CliError]]`: every `Prompt::*`, `ReplEditor::read_line`, `open_pager`, `LayeredConfig::resolve` (reads files), `edit_in_external_editor`, `Terminal` queries with a reply (`query_cursor_position`, OSC replies). This library has **no `SYNC-GATE`**; raw-mode `termios` changes are single syscalls made inside the `TerminalGuard` RAII scope and the guard restores the mode unconditionally on `Drop` (also on `$panic` unwind). All former `Result[T, string]`/`Result[.., Diagnostic]` signatures are now `Result[T, CliError]` (`CliError::to_diagnostic()` converts to the umbrella [`Diagnostic`](std-devtools-library.md)); `Option<T>` spellings are `Option[T]`.

## Table of contents

1. Parser engine & declarative `$@Cli` derive decorators (`cli::parser`)
2. Layered config, help, manpages & shell completions (`cli::config`, `cli::docs`)
3. Rich output, multi-progress, diffs, pager & prompts (`cli::rich`, `cli::prompt`)
4. Line editor & interactive REPL (`cli::repl`)
5. Worked example (`CommandBuilder` + shell completions + diff test)
6. Multiline continuation & EOF REPL states
7. Typed error model, exit codes, tree renderer & edge cases
8. Terminal control, hyperlinks & Unicode width (`cli::term`)
9. Thread-safety, ownership & complexity summary
10. Equivalent features in other standard libraries (migration tables)
11. Performance & platform notes
12. Testing & benchmark guidance
13. Export declarations (`$export`)

---

# 1. PARSER ENGINE & DECLARATIVE `$@Cli` DERIVE DECORATORS (`cli::parser`)

## 1.1 Derive Decorators (`$@Cli`, `$@Command`, `$@Arg`, `$@Subcommand`)

```vetra
# Decorators auto-generate `parse_env()`, `parse_from($list<string>)`, and `command_spec()`
$@Cli(name <- "mytool", version <- "2.1.0", about <- "Unified build & deploy CLI")
$struct: DeployCli {
    $@Arg(short <- 'v', long <- "verbose", action <- "count")
    u8 verbosity;

    $@Arg(long <- "color", default <- "auto", possible_values <- ["auto", "always", "never"])
    string color_mode;

    $@Arg(short <- 'j', long <- "jobs", env <- "MYTOOL_JOBS", range <- "1..=128")
    Option[u16] parallel_jobs;

    $@Arg(long <- "dry-run", negatable <- true) # Generates both --dry-run and --no-dry-run
    bool dry_run;

    $@Subcommand
    DeploySubcommand subcommand;
}

$@Command(about <- "Deploy a release")
$enum: DeploySubcommand {
    $@Command(about <- "Push a build to an environment", alias <- "up")
    Push { $@Arg(positional <- true, value_name <- "ENV") string env; $@Arg(long <- "tag") Option[string] tag; },
    $@Command(about <- "Roll back to the previous release")
    Rollback { $@Arg(long <- "steps", default <- "1") u32 steps; }
}
```

### `$@Arg` attribute reference

| Attribute | Type | Meaning (clap / argparse / click equivalent) |
| :--- | :--- | :--- |
| `short <- 'c'` / `long <- "name"` | char / string | `-c` / `--name`; omitted both = positional |
| `positional <- true`, `index <- n` | bool / u32 | positional argument (clap `index`, argparse positional) |
| `value_name <- "FILE"` | string | placeholder in `--help` (`metavar`) |
| `action <- "set"\|"append"\|"set_true"\|"set_false"\|"count"\|"help"\|"version"` | string | maps to `ArgAction` (clap `ArgAction`, argparse `action=`) |
| `num_args <- "1"\|"0..=1"\|"1.."\|"2"` | string | arity range (clap `num_args`, argparse `nargs`); `"1.."` = one or more |
| `default <- "x"`, `default_missing <- "x"` | string | default when absent / when the flag is given without a value (clap `default_missing_value`) |
| `env <- "NAME"` | string | env-var fallback (click `envvar`, clap `env`) |
| `possible_values <- [..]` / `value_enum <- true` | list / bool | closed set; `value_enum` derives it from a `$enum` (clap `ValueEnum`, click `Choice`) |
| `range <- "1..=128"` | string | numeric range validator |
| `value_parser <- "path_exists"\|"regex:^[a-z]+$"\|"duration"\|"socket_addr"\|"file_readable"` | string | `ValueTypeSpec` selector (clap `value_parser`) |
| `required <- true`, `required_unless <- ["a","b"]`, `required_if <- [("mode","x")]` | bool / lists | requirement rules (clap `required_unless_present`, `required_if_eq`) |
| `conflicts_with <- [..]`, `requires <- [..]`, `overrides_with <- [..]` | lists | relationships (last wins for `overrides_with`) |
| `group <- "g"` | string | `ArgGroup` membership |
| `global <- true` | bool | propagates to subcommands |
| `hide <- true`, `help_heading <- "Advanced"`, `display_order <- n` | misc | help layout (clap `hide`, `help_heading`, `display_order`) |
| `alias <- "x"`, `visible_alias <- "x"` | string | alternative names |
| `allow_negative_numbers <- true`, `allow_hyphen_values <- true`, `trailing_var_arg <- true`, `last <- true` | bool | tokens starting with `-` treated as values / everything after `--` captured |
| `delimiter <- ','` | char | split a single value into several (`--tags a,b,c`) |
| `from_file <- '@'` | char | `@args.txt` response files (argparse `fromfile_prefix_chars`, `javac @argfile`) |

## 1.2 Dynamic Builder API, Value Validators, `ArgGroup` & Typo Matcher

```vetra
$enum: ArgAction { Set, Append, SetTrue, SetFalse, Count, Help, Version }

$enum: ValueTypeSpec { AnyString, IntRange(i64 min, i64 max), FloatRange(float64 min, float64 max), PathExists, Enum($list<string> choices), RegexMatch(string pattern), DurationStr, SocketAddr, FileReadable, DirWritable, Url, IpAddr, ByteSize, Custom($fn(string) -> Result[string, string] f) }

$struct: ArgDef {
    string id;
    Option[char] short_name;
    Option[string] long_name;
    Option[string] env_var;
    ArgAction action;
    ValueTypeSpec validator;
    bool required;
    bool global;               # Propagates down into nested subcommands
    Option[string] default_val;
    $list<string> conflicts_with;
    $list<string> requires;
    string help_text;
    Option[(u32, u32)] num_args;        # inclusive arity range; None = action default
    Option[char] value_delimiter;
    $list<string> aliases;
    bool hidden;
    Option[string] help_heading;
}

$struct: ArgGroup {
    string group_id;
    $list<string> member_arg_ids;
    bool required;
    bool multiple_allowed; # false = mutually exclusive
}

$struct: ParsedMatches {
    string matched_subcommand_path;
    $map<string, $list<string>> raw_values;
    $list<string> trailing_passthrough; # Args after `--`

    $fn:"get_one"(&self, string id) -> Option[string];          # COMPUTE
    $fn:"get_many"(&self, string id) -> $list<string>;
    $fn:"get_count"(&self, string id) -> u32;
    $fn:"get_flag"(&self, string id) -> bool;
    $fn:"value_source"(&self, string id) -> ValueSource;         # where the value came from
    $fn:"subcommand"(&self) -> Option[(string, &ParsedMatches)];
    $fn:"contains"(&self, string id) -> bool;
}

$enum: ValueSource { CommandLine, Env, ConfigFile, Default, Absent }

$class: "CommandBuilder" {
    $fn:"new"(string name) -> CommandBuilder;
    $fn:"version"(self, string semver) -> CommandBuilder;
    $fn:"about"(self, string desc) -> CommandBuilder;
    $fn:"long_about"(self, string desc) -> CommandBuilder;
    $fn:"after_help"(self, string text) -> CommandBuilder;
    $fn:"arg"(self, ArgDef a) -> CommandBuilder;
    $fn:"group"(self, ArgGroup g) -> CommandBuilder;
    $fn:"subcommand"(self, CommandBuilder sub) -> CommandBuilder;
    $fn:"alias"(self, string name) -> CommandBuilder;
    $fn:"subcommand_required"(self, bool required) -> CommandBuilder;
    $fn:"allow_external_subcommands"(self, bool on) -> CommandBuilder;   # `git`-style `mytool foo` -> `mytool-foo` on PATH
    $fn:"infer_subcommands"(self, bool on) -> CommandBuilder;            # unique-prefix abbreviations (`dep` -> `deploy`)
    $fn:"parse_args"(&self, $list<string> argv) -> Result[ParsedMatches, CliError];             # COMPUTE
    $fn:"parse_known_args"(&self, $list<string> argv) -> Result[(ParsedMatches, $list<string>), CliError];   # argparse parse_known_args: unknown tokens returned
    $fn:"validate_spec"(&self) -> Result[$void, CliError];                                         # clap `debug_assert`: duplicate ids/shorts, dangling conflicts/requires/groups, positional order
    $fn:"suggest_typo"(string unknown_token, $list<string> candidates) -> Option[string]; # Damerau-Levenshtein
}
```

### Parsing algorithm (normative)

1. Expand response files (`@file`, one argument per line, `#` comments, recursion depth `<= 8`).
2. Scan tokens left to right: `--` ends option parsing; `--name=value`/`--name value` (long), `-abc` (short cluster: flags or the first value-taking short consumes the rest or the next token, `-j8` and `-j 8` both valid), `-` alone is a positional (stdin convention).
3. Long options may be abbreviated to a unique prefix only when `infer_long_args(true)`; ambiguous abbreviation -> `ERR_CLI_UNKNOWN_FLAG` listing candidates. A negatable flag `--no-x` resets `x` to `false`; later occurrences win (`overrides_with` semantics are the default for `SetTrue`/`SetFalse`).
4. Values: `num_args` bounds are enforced (`ERR_CLI_TOO_FEW_VALUES` / `ERR_CLI_TOO_MANY_VALUES`); `value_delimiter` splits one token; each value passes its `ValueTypeSpec`; failure -> `ERR_CLI_INVALID_VALUE(ArgPair { arg_id, reason })`.
5. After parsing: apply `env_var` fallbacks, then defaults; evaluate `required`, `required_unless`, `requires`, `conflicts_with`, `ArgGroup` rules; the first violation in declaration order is reported.
6. An unknown flag/subcommand produces `ERR_CLI_UNKNOWN_FLAG(name)` / `ERR_CLI_UNKNOWN_SUBCOMMAND(name)`; the message carries the `suggest_typo` result when the Damerau–Levenshtein distance is `<= max(2, len/3)`.
7. `--help`/`-h` and `--version`/`-V` are parsed as the pseudo-errors `ERR_CLI_DISPLAY_HELP` / `ERR_CLI_DISPLAY_VERSION` (exit `0`, output to stdout), mirroring clap's `ErrorKind::DisplayHelp`.

---

# 2. LAYERED CONFIG, HELP, MANPAGES & SHELL COMPLETIONS (`cli::config`, `cli::docs`)

```vetra
$enum: ShellKind { Bash, Zsh, Fish, PowerShell, Nushell, Elvish }

# sysexits.h parity plus signal/panic conventions. `discr: "external"`: the values below are the
# protocol numbers (sysexits.h, 128 + signo, Rust panic 101); the band is a nominal registration.
@error_band("E13620..E13649", discr: "external")
$enum: ExitCode : uint16 {
    OK          = 0,
    GENERAL_ERR = 1,
    USAGE       = 64, # sysexits EX_USAGE
    DATAERR     = 65, # EX_DATAERR
    NOINPUT     = 66, # EX_NOINPUT
    NOUSER      = 67, # EX_NOUSER
    NOHOST      = 68, # EX_NOHOST
    UNAVAILABLE = 69, # EX_UNAVAILABLE
    SOFTWARE    = 70, # EX_SOFTWARE
    OSERR       = 71, # EX_OSERR
    OSFILE      = 72, # EX_OSFILE
    CANTCREAT   = 73, # EX_CANTCREAT
    IOERR       = 74, # EX_IOERR
    TEMPFAIL    = 75, # EX_TEMPFAIL
    PROTOCOL    = 76, # EX_PROTOCOL
    NOPERM      = 77, # EX_NOPERM
    CONFIG      = 78, # EX_CONFIG
    PANIC       = 101, # uncaught $panic in the main routine (error doc Section 2.7)
    SIGINT      = 130, # 128 + SIGINT
    SIGTERM     = 143  # 128 + SIGTERM
}

$class: "LayeredConfig" {
    # Resolves with strict priority: CliFlag > EnvVar > ProjectFile (.toml/.yaml) > UserConfig > Default
    $fn:"resolve"(string app_name, &ParsedMatches matches, Option[string] project_cfg_path) -> $handle[Result[$map<string, string>, CliError]];   # ASYNC: reads files
    $fn:"user_config_dir"(string app_name) -> Option[string];                                       # COMPUTE: $XDG_CONFIG_HOME/<app> | ~/.config/<app> | ~/Library/Application Support/<app> | %APPDATA%\<app>
    $fn:"discover_project_file"(string start_dir, $list<string> names) -> $handle[Result[Option[string], CliError]];   # ASYNC: walks parents until a `.git`/filesystem root (Cargo/ESLint-style)
    $fn:"explain"(&self, string key) -> $list<(ValueSource, string)>;                                # every layer's value for `key`, highest precedence first (`git config --show-origin`)
}

$class: "CliDocGen" {
    $fn:"render_help_ansi"(&CommandBuilder cmd, u16 terminal_cols) -> string;
    $fn:"generate_manpage_roff"(&CommandBuilder cmd, u8 section) -> string;
    $fn:"generate_markdown_reference"(&CommandBuilder cmd) -> string;
    $fn:"generate_shell_completion"(&CommandBuilder cmd, ShellKind shell) -> string;
    $fn:"generate_dynamic_completion_script"(&CommandBuilder cmd, ShellKind shell) -> string;      # script that calls `<tool> --complete <shell> <words...>` at TAB time (clap_complete dynamic)
    $fn:"complete"(&CommandBuilder cmd, $list<string> words, u32 cursor_word) -> $list<Completion>;  # COMPUTE: what `--complete` prints
}

$struct: Completion { string value; Option[string] description; CompletionKind kind; }
$enum: CompletionKind { Subcommand, Flag, Value, File, Directory, Hostname, User, Custom }
```

- **Help rendering rules**: usage line `Usage: tool [OPTIONS] <ENV> [SUBCOMMAND]`; options grouped by `help_heading`; columns wrapped at `min(terminal_cols, 100)`; `short_help` for `-h`, `long_help` (with `long_about`/`after_help`) for `--help`; env/default/possible-values annotations appended in brackets; widths use Unicode display width (Section 8.3). Colour follows Section 3 `TerminalEnv`.
- **Manpages**: `generate_manpage_roff` emits `.TH`, `NAME`, `SYNOPSIS`, `DESCRIPTION`, `OPTIONS` (`.TP`), `SUBCOMMANDS`, `ENVIRONMENT`, `EXIT STATUS` (from the `ExitCode` table), `SEE ALSO`, honouring `SOURCE_DATE_EPOCH` for reproducible dates; one page per subcommand (`tool-deploy-push.1`).
- **Shell completion specifics**: Bash uses `complete -F` with `_init_completion` and `compopt -o nospace` for `--opt=`; Zsh emits `#compdef`/`_arguments` with descriptions; Fish `complete -c`; PowerShell `Register-ArgumentCompleter -Native`; Nushell `extern` definitions; Elvish `edit:completion:arg-completer`. Dynamic mode keeps the script constant and asks the binary at TAB time (needed for completions that depend on runtime data such as branch names).
- **Config precedence & file formats**: `LayeredConfig` merges key-by-key (not file-by-file); TOML/YAML/JSON accepted via `$std::file`; unknown keys under `strict = true` -> `ERR_CLI_CONFIG_PARSE_FAILED`; every config key maps to an `ArgDef.id` (dots for nesting: `deploy.push.tag`). Layering mirrors the package manager and `$std::backend` `load_config` (see [`std-backend-library.md`](../backend/std-backend-library.md) Section 2.4).

---

# 3. RICH OUTPUT, MULTI-PROGRESS, DIFFS, PAGER & PROMPTS (`cli::rich`, `cli::prompt`)

## 3.1 Environment-Aware Styling, Tables, Trees, Progress & Diffs

```vetra
$struct: TerminalEnv {
    bool is_stdout_tty;
    bool is_stderr_tty;
    bool no_color_env;       # Respects NO_COLOR and TERM=dumb
    bool truecolor_supported;
    bool is_ci_runner;
    u16 width_cols;
    u16 height_rows;
    bool unicode_supported;  # UTF-8 locale / Windows UTF-8 console
    bool hyperlinks_supported;   # OSC 8
    bool is_stdin_tty;

    $fn:"detect"() -> TerminalEnv;                            # COMPUTE
}

$enum: OutputFormat { HumanTable, JsonCompact, JsonPretty, Yaml, Csv, Tsv, NdJson }

$class: "CliTable" {
    $fn:"new"($list<string> headers) -> CliTable;
    $fn:"add_row"(&mut self, $list<string> cells) -> $void;
    $fn:"set_border_unicode"(&mut self, bool rounded) -> $void;
    $fn:"render_formatted"(&self, OutputFormat fmt) -> string;
    $fn:"set_column_align"(&mut self, u32 col, Align align) -> $void;             # Left | Right | Center (numbers right-aligned by default)
    $fn:"set_max_width"(&mut self, u16 cols) -> $void;                             # wrap/truncate cells (ellipsis `…`) to fit
}

$enum: Align { Left, Right, Center }

$class: "ProgressBar" {
    $fn:"new"(u64 total_units, string template_str) -> ProgressBar;
    $fn:"inc"(&self, u64 delta) -> $void;      # Atomic lock-free update safe across $tc worker pools
    $fn:"set_message"(&self, string msg) -> $void;
    $fn:"eta_seconds"(&self) -> float64;
    $fn:"throughput_per_sec"(&self) -> float64;
    $fn:"finish_with_message"(&self, string msg) -> $void;
    $fn:"set_position"(&self, u64 pos) -> $void;
    $fn:"abandon"(&self) -> $void;                                              # leave the bar on screen in its current state
    $fn:"suspend"(&self, $fn() -> $void f) -> $void;                            # hide the bar while `f` prints (indicatif `suspend`) so logs do not tear it
}

$class: "MultiProgress" {
    $fn:"new"() -> MultiProgress;
    $fn:"add_bar"(&mut self, ProgressBar bar) -> u32;
    $fn:"add_spinner"(&mut self, string label, $list<string> frames) -> u32;
    $fn:"remove"(&mut self, u32 id) -> $void;
}

$class: "DiffPrinter" {
    $fn:"unified_color"(string old_label, string new_label, string old_text, string new_text, u16 context_lines) -> string;
    $fn:"side_by_side"(string old_text, string new_text, u16 terminal_width) -> string;
    $fn:"word_diff"(string old_text, string new_text) -> string;                  # inline word-level highlights (git diff --word-diff)
}

$fn:"open_pager"(string content, string fallback_pager) -> $handle[Result[$void, CliError]];     # ASYNC
```

- **Progress template syntax** (indicatif-compatible): `"{spinner} [{elapsed_precise}] [{bar:40.cyan/blue}] {pos}/{len} ({eta}) {msg}"`; keys `{pos} {len} {percent} {per_sec} {bytes} {total_bytes} {bytes_per_sec} {elapsed} {elapsed_precise} {eta} {eta_precise} {msg} {prefix} {wide_bar}`. When `stderr` is not a TTY the bar degrades to a single line per 5 % (or per 10 s) so CI logs stay readable; `CI`/`NO_COLOR` also disable animation.
- **Output formats**: `--format json|yaml|table|csv|tsv|ndjson` is produced from one in-memory table; `JsonPretty` uses 2-space indent and stable key order; `NdJson` streams one object per row (usable with unbounded results and `jq -c`); `Csv` follows RFC 4180 (CRLF line ends, quotes doubled).
- **Diff algorithm**: Myers `O(ND)` with the linear-space refinement; `unified_color` colours with SGR 31/32 and hunk headers 36; on whitespace-only changes it prefixes visible markers (`·`, `→`) when colour is disabled.

## 3.2 Interactive Prompts (`Input`, `Password`, `Confirm`, `Select`, `MultiSelect`, `FuzzySelect`)

```vetra
$class: "Prompt" {
    $fn:"input"(string label, Option[string] default_val, $fn(string) -> Result[$void, string] validate) -> $handle[Result[string, CliError]];
    $fn:"password"(string label, bool show_asterisks) -> $handle[Result[string, CliError]];
    $fn:"confirm"(string label, bool default_yes) -> $handle[Result[bool, CliError]];
    $fn:"select"(string label, $list<string> options, u32 default_idx) -> $handle[Result[u32, CliError]];
    $fn:"multi_select"(string label, $list<string> options, $list<u32> defaults) -> $handle[Result[$list<u32>, CliError]];
    $fn:"fuzzy_select"(string label, $list<string> options) -> $handle[Result[u32, CliError]];
    $fn:"edit_in_external_editor"(string initial_text, string extension) -> $handle[Result[string, CliError]];
    $fn:"autocomplete"(string label, $fn(string) -> $list<string> suggest) -> $handle[Result[string, CliError]];   # inquire `Text` with suggestions
    $fn:"date"(string label, Option[string] default_iso) -> $handle[Result[string, CliError]];                      # ISO-8601 date with calendar picker where supported
    $fn:"path"(string label, bool must_exist) -> $handle[Result[string, CliError]];                                 # tab-completes file names
}
```

- **Non-interactive behaviour**: if `stdin` is not a TTY every prompt returns `ERR_CLI_NOT_A_TTY` unless a default exists, in which case the default is returned and a note `(using default: X)` is written to stderr; `CI=true`/`--yes` pre-answer `confirm` with `default_yes`/`true`. `Prompt` writes to **stderr** (so `tool | other` pipelines are not polluted) unless `to_stdout(true)`.
- **Editor**: `$VISUAL` then `$EDITOR` then `vi` (`notepad` on Windows); the temp file has the given `extension`, mode `0600`, and is removed after read; editor failure (non-zero exit) -> `ERR_CLI_EDITOR_FAILED(command)`.
- **Fuzzy matching**: Smith–Waterman-style scoring with bonuses for word boundaries and consecutive matches (fzf `v2` scheme), `O(P·T)`; ties broken by shorter candidate then earlier index.

---

# 4. LINE EDITOR & INTERACTIVE `REPL` (`cli::repl`)

```vetra
$enum: EditMode { Emacs, ViInsert, ViNormal }

$struct: $state_repl_reading    { $id: 0; string current_line; u32 cursor_byte; }
$struct: $state_repl_completing { $id: 1; string prefix; $list<string> candidates; u32 active_idx; }
$struct: $state_repl_history_s  { $id: 2; string reverse_search_query; Option[u32] match_idx; }
$struct: $state_repl_executing  { $id: 3; string submitted_cmd; u64 exec_start_ns; }
$struct: $state_repl_multiline_cont { $id: 4; u32 unclosed_delimiter_depth; string accumulated_lines; }
$struct: $state_repl_eof_exit   { $id: 5; u32 history_entries_flushed; i32 final_exit_code; }

$stmac: ($name <- "cli_repl_fsm"; $model <- "deterministic-finite-automaton") {
    $current_state: &$state_repl_reading;

    $transition: ($from <- &$state_repl_reading, $to <- &$state_repl_completing, $guard <- (tab_press == true)) {
        $current_state <- &$state_repl_completing;
    }
    $transition: ($from <- &$state_repl_reading, $to <- &$state_repl_history_s, $guard <- (ctrl_r == true)) {
        $current_state <- &$state_repl_history_s;
    }
    $transition: ($from <- &$state_repl_completing, $to <- &$state_repl_reading, $guard <- (accept_or_esc == true)) {
        $current_state <- &$state_repl_reading;
    }
    $transition: ($from <- &$state_repl_history_s, $to <- &$state_repl_reading, $guard <- (accept_or_esc == true)) {
        $current_state <- &$state_repl_reading;
    }
    $transition: ($from <- &$state_repl_reading, $to <- &$state_repl_executing, $guard <- (submit_complete == true)) {
        $current_state <- &$state_repl_executing;
    }
    $transition: ($from <- &$state_repl_executing, $to <- &$state_repl_reading, $guard <- (command_done == true)) {
        $current_state <- &$state_repl_reading;
    }
    $transition: ($from <- &$state_repl_reading, $to <- &$state_repl_multiline_cont, $guard <- (submit_incomplete == true)) {
        $current_state <- &$state_repl_multiline_cont;
    }
    $transition: ($from <- &$state_repl_multiline_cont, $to <- &$state_repl_executing, $guard <- (submit_complete == true)) {
        $current_state <- &$state_repl_executing;
    }
    $transition: ($from <- &$state_repl_multiline_cont, $to <- &$state_repl_reading, $guard <- (ctrl_c == true)) {
        $current_state <- &$state_repl_reading;       # abandon the partial input
    }
    $transition: ($from <- &$state_repl_reading, $to <- &$state_repl_eof_exit, $guard <- (ctrl_d_on_empty_line == true)) {
        $current_state <- &$state_repl_eof_exit;
    }
}

$class: "ReplEditor" {
    $fn:"new"(string prompt_str, EditMode mode, Option[string] history_file) -> ReplEditor;
    $fn:"set_highlighter"(&mut self, $fn(string) -> string ansi_highlight_fn) -> $void;
    $fn:"set_completer"(&mut self, $fn(string, u32) -> $list<string> complete_fn) -> $void;
    $fn:"read_line"(&mut self) -> $handle[Result[Option[string], CliError]]; # ASYNC; None on Ctrl+D EOF
    $fn:"set_hinter"(&mut self, $fn(string) -> Option[string] hint_fn) -> $void;                  # fish-style grey suggestion, accepted with Right/End
    $fn:"set_validator"(&mut self, $fn(string) -> LineValidation f) -> $void;                      # Complete | Incomplete (-> multiline) | Invalid(msg)
    $fn:"set_history_limit"(&mut self, u32 max_entries) -> $void;                                   # default 10000; dedupe consecutive duplicates
    $fn:"add_history"(&mut self, string line) -> $void;
    $fn:"save_history"(&self) -> $handle[Result[$void, CliError]];                                  # ASYNC: atomic write (temp + rename), mode 0600
    $fn:"bind_key"(&mut self, string chord, EditorCommand cmd) -> $void;                            # "C-x C-e" opens $EDITOR (readline `edit-and-execute-command`)
    $fn:"external_printer"(&self) -> ExternalPrinter;                                               # print above the prompt from other routines without tearing the line
}

$enum: LineValidation { Complete, Incomplete, Invalid(string) }
```

- **Key bindings** (Emacs mode, readline-compatible): `C-a/C-e` line start/end, `C-b/C-f` char, `M-b/M-f` word, `C-k/C-u/C-w` kill to end/start/word into the **kill ring**, `C-y` yank, `M-y` rotate ring, `C-_` undo, `C-l` clear, `C-r/C-s` incremental history search, `C-p/C-n` history, `Tab` complete (double-tab lists), `M-.` insert last argument, `C-t` transpose, `M-u/M-l/M-c` case. Vi mode: `Esc` -> `ViNormal`; `h j k l w b e 0 $ ^ x dd cc yy p P u .` with counts and text objects (`ciw`, `di"`).
- **Terminal protocol**: bracketed paste (`CSI ?2004h`) so pasted newlines do not execute; resize via `SIGWINCH`/console buffer events redraws the line; wide characters use Unicode display width; cursor position queries (`CSI 6n`) with a `50 ms` reply timeout, fallback to estimating from `TerminalEnv`.
- **Safety**: history file permissions `0600`; lines beginning with a space are not recorded when `history_ignore_space(true)`; `read_line` never allocates per keystroke after warm-up (line buffer `$tier2_dram` slab, `O(L)` redraw of the changed suffix).

---

# 5. WORKED EXAMPLE (`CommandBuilder` + Shell Completions + Diff Test)

```vetra
at $env:$path::$default <- "std.devtools.cli" get .

$test: "cli_parser_typo_and_completions" {
    $var: CommandBuilder app <- CommandBuilder::new("regctl")
        .version("1.4.0")
        .arg(ArgDef { id: "verbose", short_name: Some('v'), long_name: Some("verbose"), action: ArgAction::Count, .. })
        .subcommand(CommandBuilder::new("flash").about("Flash target device"));

    $var: Result[ParsedMatches, CliError] bad <- app.parse_args(["flsh"]);
    assert_true(bad.is_err());
    assert_eq(CommandBuilder::suggest_typo("flsh", ["flash", "build"]), Some("flash"));

    $var: string zsh_comp <- CliDocGen::generate_shell_completion(&app, ShellKind::Zsh);
    assert_true(zsh_comp.contains("#compdef regctl"));
}
```

## 5.1 Complete CLI: derive parser + layered config + table output + progress + exit codes

```vetra
at $env:$path::$default <- "std.devtools.cli" get { "DeployCli", "LayeredConfig", "CliTable", "OutputFormat", "ProgressBar", "TerminalEnv", "CliError", "ExitCode", "cli_error_to_exit_code" }

$async $fn:"run_deploy"($list<string> argv) -> ExitCode {
    $var: Result[DeployCli, CliError] parsed <- DeployCli::parse_from(argv);
    $match (parsed) {
        Err(CliError::ERR_CLI_DISPLAY_HELP) -> { $ret ExitCode::OK; },        # help text already printed
        Err(e) -> { $std::io::eprintln("{e}"); $ret cli_error_to_exit_code(e); },
        Ok(cli) -> {
            $var: TerminalEnv env <- TerminalEnv::detect();
            $var: ParsedMatches m <- DeployCli::command_spec().parse_args(argv).unwrap();
            $var: $map<string, string> cfg <- (await LayeredConfig::resolve("mytool", &m, Some("mytool.toml"))).unwrap_or($map::new());

            $var: ProgressBar bar <- ProgressBar::new(100u64, "{spinner} [{bar:30}] {pos}/{len} {msg}");
            for (step in 0..100) { bar.inc(1u64); await $std::time::sleep_ms(10u32); }
            bar.finish_with_message("deployed");

            $var: CliTable t <- CliTable::new(["env", "version", "status"]);
            t.add_row(["prod", "2.1.0", "ok"]);
            $var: OutputFormat fmt <- OutputFormat::JsonCompact;
            $if (env.is_stdout_tty) { fmt = OutputFormat::HumanTable; }
            $std::io::println(t.render_formatted(fmt));
            $ret ExitCode::OK;
        }
    }
}
```

## 5.2 Interactive wizard with graceful cancellation
```vetra
at $env:$path::$default <- "std.devtools.cli" get { "Prompt", "CliError", "ExitCode" }

$async $fn:"init_wizard"() -> Result[(string, bool, u32), CliError] {
    $var: string name <- await Prompt::input("Project name", Some("my-app"), ($fn(string s) -> Result[$void, string] {
        $if (s.is_empty() || s.contains(' ')) { $ret Err("no spaces, not empty"); }
        $ret Ok(());
    }))?;
    $var: bool git <- await Prompt::confirm("Initialise git?", true)?;
    $var: u32 tmpl <- await Prompt::select("Template", ["bin", "lib", "workspace"], 0u)?;
    $ret Ok((name, git, tmpl));              # Ctrl+C/Esc yields Err(ERR_CLI_PROMPT_CANCELLED) -> exit 130 via cli_error_to_exit_code
}
```

---

# 6. MULTILINE CONTINUATION & EOF REPL STATES

The states `$state_repl_multiline_cont` and `$state_repl_eof_exit` are defined with the REPL machine in Section 4 and wired into `cli_repl_fsm`; they were previously declared but unreachable. `submit_incomplete` is produced by the `LineValidation::Incomplete` result of the validator (unclosed `(`/`[`/`{`, unterminated string or heredoc, trailing `\`), and `unclosed_delimiter_depth` is the nesting depth the continuation prompt (`...>`) displays.

```vetra
$fn:"balanced_validator"(string line) -> LineValidation {
    $var: i32 depth <- 0;
    for (ch in line.chars()) {
        $match (ch) { '(' | '[' | '{' -> { depth += 1; }, ')' | ']' | '}' -> { depth -= 1; }, _ -> {} }
    }
    $if (depth < 0) { $ret LineValidation::Invalid("unmatched closer"); }
    $if (depth > 0) { $ret LineValidation::Incomplete; }
    $ret LineValidation::Complete;
}
```

- `$state_repl_eof_exit.final_exit_code` is `0` for a clean Ctrl+D, `130` after a Ctrl+C-driven exit in non-interactive mode; the history is flushed (`history_entries_flushed` entries written) before the machine halts.

---

# 7. TYPED ERROR MODEL, EXIT CODES, TREE RENDERER & EDGE CASES (`$std::devtools::cli`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `CliError` -> `@error_band("E10540..E10559")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

## 7.1 Typed `CliError`

```vetra
$struct: ArgPair { string first; string second; }      # payload of two-string variants: (arg_id, reason) / (arg_id, other_arg_id) / (group member, group member)

@error_band("E10540..E10559")
$enum: CliError : uint16 {
    ERR_CLI_UNKNOWN_FLAG(string),            # 10540: includes optional Damerau-Levenshtein suggestion (legacy ErrUnknownFlag)
    ERR_CLI_MISSING_REQUIRED_ARG(string),    # 10541: (legacy ErrMissingRequiredArg)
    ERR_CLI_ARG_GROUP_CONFLICT(ArgPair),      # 10542: (first, second) ids; (legacy ErrArgGroupConflict)
    ERR_CLI_INVALID_VALUE(ArgPair),          # 10543: (arg_id, reason) (legacy ErrInvalidValue)
    ERR_CLI_PROMPT_CANCELLED = 10544,        # user pressed Ctrl+C / Esc in Prompt (legacy ErrPromptCancelled)
    ERR_CLI_REPL_EOF = 10545,                # Ctrl+D on empty line (legacy ErrReplEof)
    ERR_CLI_CONFIG_PARSE_FAILED(string),     # 10546: (legacy ErrConfigParseFailed)
    ERR_CLI_PAGER_SPAWN_FAILED(string),      # 10547: (legacy ErrPagerSpawnFailed)
    ERR_CLI_UNKNOWN_SUBCOMMAND(string),      # 10548: name (with suggestion)
    ERR_CLI_TOO_MANY_VALUES(string),         # 10549: arg_id exceeded num_args max
    ERR_CLI_TOO_FEW_VALUES(string),          # 10550: arg_id below num_args min
    ERR_CLI_ARG_REQUIRES(ArgPair),           # 10551: (arg_id, required_arg_id) missing
    ERR_CLI_DISPLAY_HELP = 10552,            # `--help` requested (not a failure; exit 0)
    ERR_CLI_DISPLAY_VERSION = 10553,         # `--version` requested (not a failure; exit 0)
    ERR_CLI_NOT_A_TTY = 10554,               # interactive prompt without a TTY and without a default
    ERR_CLI_TERMINAL_UNSUPPORTED = 10555,    # terminal lacks a required capability (cursor queries, raw mode)
    ERR_CLI_EDITOR_FAILED(string),           # 10556: external editor exited non-zero / not found
    ERR_CLI_SPEC_INVALID(string),            # 10557: command spec bug caught by validate_spec (duplicate id/short, dangling reference)
    ERR_CLI_CANCELLED = 10558,               # handle dropped / CancelToken fired during an ASYNC prompt or pager
    ERR_CLI_IO_ERRNO(i32)                    # 10559: any other errno (payload)
}

$fn:"cli_error_to_exit_code"(CliError err) -> ExitCode;
```

| `CliError` | `ExitCode` | Output stream |
| :--- | :--- | :--- |
| `DISPLAY_HELP`, `DISPLAY_VERSION` | `OK (0)` | stdout |
| `UNKNOWN_FLAG`, `UNKNOWN_SUBCOMMAND`, `MISSING_REQUIRED_ARG`, `ARG_GROUP_CONFLICT`, `INVALID_VALUE`, `TOO_MANY_VALUES`, `TOO_FEW_VALUES`, `ARG_REQUIRES` | `USAGE (64)` | stderr (+ usage line) |
| `CONFIG_PARSE_FAILED` | `CONFIG (78)` | stderr |
| `PAGER_SPAWN_FAILED` | `UNAVAILABLE (69)` (output is then printed unpaged) | stderr |
| `EDITOR_FAILED`, `IO_ERRNO` | `IOERR (74)` | stderr |
| `PROMPT_CANCELLED`, `CANCELLED` | `SIGINT (130)` | none |
| `REPL_EOF` | `OK (0)` | none |
| `NOT_A_TTY`, `TERMINAL_UNSUPPORTED` | `UNAVAILABLE (69)` | stderr |
| `SPEC_INVALID` | `SOFTWARE (70)` | stderr (a bug in the tool, not the user's input) |

> Note: the sysexits `USAGE (64)` applies to tools built on this library. The `vetra` toolchain itself uses the exit classes of [`vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) §5.3 (usage = `2`); both tables coexist and a binary selects one with the proposed `$@Cli(exit_policy <- "sysexits" | "vetra")` key (default `"sysexits"`). > **PENDING CONVENTION (R2-G3-02)**: the `exit_policy` key of `$@Cli` (and the other `$@Cli`/`$@Arg` attribute keys of Section 1.1) are proposed spellings; conventions define `$@derive` only.

## 7.2 Tree renderer and diagnostics bridge

```vetra
$struct: TreeNode {
    string label;
    $list<TreeNode> children;
}

$class: "CliTree" {
    $fn:"render_unicode"(TreeNode &root, bool color_enabled) -> string;
    $fn:"render_ascii"(TreeNode &root) -> string;                      # `|--`, `` `-- `` for non-UTF-8 terminals
}

$fn:"cli_error_to_diagnostic"(CliError err, &CommandBuilder cmd) -> Diagnostic;       # rustc-style: error line, usage hint, `tip: did you mean ...`
```

**Edge cases**:
- `CommandBuilder::parse_args` stops flag parsing at `--` and places all subsequent tokens verbatim into `ParsedMatches.trailing_passthrough` (so `-v` after `--` is passed to the child tool, not consumed).
- `TerminalEnv::detect()` disables ANSI color whenever `NO_COLOR` is non-empty, `TERM == "dumb"`, or `!is_stdout_tty` (unless `CLICOLOR_FORCE`/`FORCE_COLOR` is set; `CLICOLOR=0` also disables).
- `Prompt::password` disables terminal echo via raw `termios` / Windows Console mode and restores echo unconditionally on `Drop` even if the user cancels with `Ctrl+C`.
- `ProgressBar::inc` uses lock-free atomics and throttles terminal redraws (default ~15–20 Hz) so calling `inc(1)` inside a tight loop across `$tc` workers never bottlenecks on stdout writes.
- Arguments are bytes on POSIX: `argv` entries that are not valid UTF-8 are carried as `PathBuf`-style raw values (`ValueTypeSpec::PathExists`/`FileReadable` accept them); other validators return `ERR_CLI_INVALID_VALUE(ArgPair { id, "not valid UTF-8" })` rather than lossy-converting. On Windows `argv` is UTF-16 converted to UTF-8 with lone surrogates rejected the same way.
- A flag value starting with `-` must use `--name=-5` or `allow_hyphen_values`; `allow_negative_numbers` makes `-5` a value only when no short flag is a digit.
- `parse_args` never exits the process; only the generated `parse_env()` convenience maps `Err` to print + exit (`ERR_CLI_DISPLAY_HELP` -> stdout/exit 0, others -> stderr/exit per the table above).
- Broken pipe: writing to a closed stdout (`tool | head`) is treated as normal termination (`EPIPE` -> exit `0` silently) by `$std::io::println`; prompts and pager do not crash on `SIGPIPE`.

---

# 8. TERMINAL CONTROL, HYPERLINKS & UNICODE WIDTH (`cli::term`)

## 8.1 Terminal control primitives

```vetra
$struct: Style { Option[Color] fg; Option[Color] bg; bool bold; bool dim; bool italic; bool underline; bool strike; bool reverse; Option[string] hyperlink; }
$enum: Color { Ansi16(u8), Ansi256(u8), Rgb(u8, u8, u8), Default }

$class: "Terminal" {
    $fn:"styled"(string text, Style s, &TerminalEnv env) -> string;                   # COMPUTE: SGR sequences (downgrades Rgb -> 256 -> 16 -> none per env capability)
    $fn:"hyperlink"(string text, string url, &TerminalEnv env) -> string;             # OSC 8 `ESC ] 8 ; ; url ST text ESC ] 8 ; ; ST`; plain `text (url)` when unsupported
    $fn:"strip_ansi"(string s) -> string;                                              # COMPUTE: CSI/OSC removal for width and piping
    $fn:"enter_alt_screen"() -> Result[TerminalGuard, CliError];                       # `CSI ?1049h`; guard restores on Drop (also on panic)
    $fn:"enable_raw_mode"() -> Result[TerminalGuard, CliError];                        # termios cfmakeraw / Windows ENABLE_* flags
    $fn:"clear_line"() -> string;   $fn:"cursor_up"(u16 n) -> string;   $fn:"cursor_to"(u16 row, u16 col) -> string;
    $fn:"query_cursor_position"() -> $handle[Result[(u16, u16), CliError]];            # ASYNC: `CSI 6n`, reply parsed with a 50 ms timeout
    $fn:"set_title"(string title) -> string;                                           # OSC 0/2
    $fn:"copy_to_clipboard_osc52"(string text) -> string;                              # OSC 52 (works over SSH where the terminal allows it)
}
```

- Colour downgrade table: 24-bit (`COLORTERM=truecolor|24bit`) -> 256-colour (`TERM=*-256color`) -> 16-colour (any ANSI TTY) -> none (`NO_COLOR`, non-TTY, `TERM=dumb`). Windows 10 1511+ consoles enable `ENABLE_VIRTUAL_TERMINAL_PROCESSING`; legacy consoles use the console API fallback for colours only.
- Raw mode is always entered through `TerminalGuard` (RAII); a `$panic` or `SIGINT` restores cooked mode, shows the cursor, leaves the alternate screen and re-enables line wrap. A SIGTSTP/SIGCONT cycle (Ctrl+Z) restores/re-enters raw mode around the suspension.

## 8.2 Width and wrapping

`display_width(s)` implements UAX #11 East Asian Width (W/F = 2 columns, A = 1 unless `ambiguous_wide(true)`), zero width for combining marks (Mn/Me), ZWJ sequences and variation selectors; emoji presentation sequences count 2. `wrap(s, cols)` breaks at UAX #14 line-break opportunities, never inside a grapheme cluster, and never splits an ANSI/OSC sequence (sequences are zero-width tokens). Table cells and help text use these functions, so CJK/emoji content aligns correctly.

## 8.3 Environment variables honoured

| Variable | Effect |
| :--- | :--- |
| `NO_COLOR` (non-empty) | disable colour (https://no-color.org); `CLICOLOR=0` same; `CLICOLOR_FORCE`/`FORCE_COLOR` (non-`0`) force colour on non-TTY |
| `TERM=dumb`, `COLORTERM`, `TERM` suffix | capability detection |
| `COLUMNS`, `LINES` | override detected size (width never `< 20`) |
| `CI` (any non-empty), `GITHUB_ACTIONS`, `TF_BUILD`, `BUILDKITE`, `GITLAB_CI` | `is_ci_runner`: no animation, no prompts without defaults, line-oriented progress |
| `PAGER`, `LESS` | `open_pager` uses `$PAGER` (default `less`; sets `LESS=FRX` when unset so short output exits and colours pass through) |
| `VISUAL`, `EDITOR` | `Prompt::edit_in_external_editor` |
| `XDG_CONFIG_HOME`, `XDG_STATE_HOME` | config / history locations |
| `SOURCE_DATE_EPOCH` | reproducible manpage dates |
| `<APP>_LOG`, `<APP>_COLOR` | per-app overrides (`MYTOOL_COLOR=never`) |

---

# 9. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `CommandBuilder` | yes | yes (immutable post-build) | Owns `ArgDef` & subcommand tree | `O(N)` parse (`N` argv tokens); `O(A)` validate (`A` args) |
| `ParsedMatches` | yes | yes | Owns parsed value map | `O(1)` `get_one` / `get_flag` |
| `ProgressBar` / `MultiProgress` | yes | yes (atomic counter + render mutex) | Shared across worker `$routine`s | `O(1)` lock-free `inc()` |
| `CliTable` | yes | no | Owns cell strings | `O(R·C)` render; width pass `O(total chars)` |
| `Prompt` | yes | no (one prompt at a time per terminal; a process-wide terminal lock serialises prompts) | Borrows terminal | human-bound |
| `ReplEditor` | yes | no | Owns terminal state & history buffer | `O(L)` line highlight/complete |
| `TerminalGuard` | no (restores the terminal of the creating routine) | no | Owns saved termios | `O(1)` |

---

# 10. EQUIVALENT FEATURES IN OTHER STANDARD LIBRARIES (MIGRATION TABLES)

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| CLI Parser + Derive | `getopt_long` / `argp` / `CLI11` / `cxxopts` | `argparse` / `typer` / `click` | `clap` (`#[derive(Parser)]`) | `picocli` (`@Command`, `@Option`) | `$@Cli`, `CommandBuilder` |
| Subcommands / external subcommands | `git`-style dispatch | `argparse` subparsers, `click.Group` | `clap::Subcommand`, `allow_external_subcommands` | picocli `@Command(subcommands=...)` | `$@Subcommand`, `allow_external_subcommands` |
| Mutually exclusive / required groups | CLI11 `add_option_group` | `add_mutually_exclusive_group` | `ArgGroup` | picocli `@ArgGroup` | `ArgGroup` |
| Value validation / enums | manual | `type=`, `choices=`, `click.Choice` | `value_parser`, `ValueEnum` | picocli `converter`, `completionCandidates` | `ValueTypeSpec`, `possible_values`, `value_enum` |
| Env-var fallback / config layering | `getenv` | `click envvar`, `configargparse` | `clap env`, `figment`/`config` | picocli `defaultValueProvider` | `env`, `LayeredConfig` |
| Response files | `@file` (GCC) | `fromfile_prefix_chars` | `argfile`/`clap` `@` | `@argfiles` (javac, picocli) | `from_file <- '@'` |
| Help / man / completions | `help2man` | `argcomplete`, `click-man` | `clap_complete`, `clap_mangen` | picocli `AutoComplete`, `ManPageGenerator` | `CliDocGen` |
| Rich tables / Progress | none | `rich` / `tqdm` | `indicatif` / `comfy-table` | `jline` / progressbar | `CliTable`, `ProgressBar`, `MultiProgress` |
| Colours / styles / hyperlinks | `ncurses`, libcolor | `rich`, `colorama` | `owo-colors`, `anstyle`, `supports-color`, `supports-hyperlinks` | picocli ANSI, `jansi` | `Terminal::styled/hyperlink`, `TerminalEnv` |
| Interactive Prompts | none | `questionary` / `InquirerPy`, `click.prompt/confirm` | `dialoguer` / `inquire` | `JLine` | `Prompt` |
| Line Editor / REPL | `readline` / `linenoise` / `libedit` | `prompt_toolkit`, `readline` | `rustyline` / `reedline` | `JLine 3` | `ReplEditor`, `cli_repl_fsm` |
| Pager / editor spawn | `popen("less")`, `$EDITOR` | `pydoc.pager`, `click.edit` | `pager`, `edit` crate | none | `open_pager`, `edit_in_external_editor` |
| Exit codes | `sysexits.h` | `os.EX_*`, `sys.exit` | `std::process::ExitCode`, `sysexits` crate | `System.exit`, picocli `ExitCode` | `ExitCode` enum |
| Testing CLIs | shell tests | `click.testing.CliRunner`, `pytest` | `assert_cmd`, `trycmd`, `insta` | picocli `CommandLine.execute` | pseudo-TTY `MockTerminalBackend` (Section 12) |

---

# 11. PERFORMANCE & PLATFORM NOTES

- **Completion Generation**: `CliDocGen::generate_shell_completion` emits static shell scripts at build time (`0 ms` runtime overhead) or dynamic `--complete` callbacks for large subcommand trees.
- **Windows Console**: `TerminalEnv::detect()` automatically enables `ENABLE_VIRTUAL_TERMINAL_PROCESSING` on Windows 10+ consoles so ANSI colors, spinners, and `DiffPrinter` render identically to POSIX terminals.
- **Startup latency**: `parse_args` over 100 arguments and 500 `ArgDef`s runs in `< 50 µs` (the spec is a compile-time `static` built by `$@Cli`; no allocation on the success path except value strings); help rendering is lazy. A CLI hello-world initialises in `< 1 ms` before `$main`.
- **Binary size**: `$@Cli` generates the spec as a single read-only table (`~40 bytes` per `ArgDef`); completion/man generators are link-time optional (`cli::docs` can be excluded with the `no_docs` feature for embedded tools).
- **Terminal I/O**: output is assembled in a per-routine buffer and written with one `write` per frame; progress redraws are rate-limited (`16 ms`) and use cursor-relative updates so scrollback is not polluted; on Windows the same VT sequences are used (no `WriteConsoleOutput` path).
- **Pager**: only started when `stdout` is a TTY and the content exceeds the screen height (`height_rows`); `less -FRX` semantics are replicated so short content does not enter the alternate screen.
- **Determinism**: help, man and completion output is a pure function of the command spec and `TerminalEnv` (no locale, clock or randomness except `SOURCE_DATE_EPOCH`), so goldens are stable across machines.

---

# 12. TESTING & BENCHMARK GUIDANCE

- Test `CommandBuilder::parse_args` with synthetic `argv` lists covering `--`, `-vvv` count flags, `--no-dry-run` negation, `ArgGroup` mutual exclusion, and `LayeredConfig` precedence (`CLI > Env > Local > User > Default`).
- Test `ReplEditor` and `Prompt` via pseudo-TTY / `MockTerminalBackend` without requiring an interactive user.
- Mandatory test matrix: (1) short-flag clustering `-vvj8`, (2) `--name=value` vs `--name value` vs abbreviations, (3) `num_args` bounds, (4) env/default/config source tracking (`value_source`), (5) `validate_spec` catches duplicate short flags, (6) help/man/completion goldens for 3 widths (40/80/120 columns), (7) NO_COLOR / CI / non-TTY matrices for `TerminalEnv`, (8) prompt cancellation and non-TTY defaults, (9) REPL multiline + bracketed paste + Vi mode, (10) Unicode width table (CJK, emoji ZWJ, combining marks) and ANSI-aware wrapping, (11) `TerminalGuard` restore on `$panic`, (12) EPIPE tolerance.

```vetra
$test: "short_cluster_and_precedence" {
    $var: CommandBuilder app <- CommandBuilder::new("t")
        .arg(ArgDef { id: "verbose", short_name: Some('v'), action: ArgAction::Count, .. })
        .arg(ArgDef { id: "jobs", short_name: Some('j'), long_name: Some("jobs"), env_var: Some("T_JOBS"), action: ArgAction::Set,
                      validator: ValueTypeSpec::IntRange(1, 128), default_val: Some("4"), .. });
    $var: ParsedMatches m <- app.parse_args(["-vvj8"]).unwrap();
    assert_eq(m.get_count("verbose"), 2u32);
    assert_eq(m.get_one("jobs"), Some("8"));
    assert_eq(m.value_source("jobs"), ValueSource::CommandLine);
    assert_eq(app.parse_args(["-j0"]).err(), Some(CliError::ERR_CLI_INVALID_VALUE(ArgPair { first: "jobs", second: "0 is not in 1..=128" })));
}

$test: "help_goldens_by_width" {
    $var: CommandBuilder app <- sample_app();
    for (w in [40u16, 80u16, 120u16]) {
        assert_eq(CliDocGen::render_help_ansi(&app, w), golden("help", w));
    }
}

$test: "unicode_width_cjk_emoji" {
    assert_eq(display_width("日本語"), 6u32);
    assert_eq(display_width("e\u{0301}"), 1u32);           # combining acute
    assert_eq(display_width("👨‍👩‍👧"), 2u32);                 # ZWJ family sequence
}

$bench: "parse_100_args"(iterations: 200, warmup: 20) {
    $var: CommandBuilder app <- big_app(500);
    $var: $list<string> argv <- synthetic_argv(100);
    for (i in 0..10000) { black_box(app.parse_args(argv.clone())); }
}
```

---

# 13. EXPORT DECLARATIONS ($export)

This is the single authoritative `$export` block of the module (merging the former Section 6 manifest and the addendum):

```vetra
$export: {
    $enum: {
        ArgAction, ValueTypeSpec, ValueSource, ShellKind, ExitCode, CompletionKind, OutputFormat, Align,
        EditMode, LineValidation, Color, CliError
    };
    $struct: {
        ArgDef, ArgGroup, ArgPair, ParsedMatches, Completion, TerminalEnv, Style, TreeNode,
        $state_repl_reading, $state_repl_completing, $state_repl_history_s,
        $state_repl_executing, $state_repl_multiline_cont, $state_repl_eof_exit
    };
    $obj: {
        CommandBuilder, LayeredConfig, CliDocGen, CliTable, ProgressBar, MultiProgress,
        DiffPrinter, Prompt, ReplEditor, CliTree, Terminal
    };
    $fn: { open_pager, cli_error_to_exit_code, cli_error_to_diagnostic, balanced_validator };
    $stmac: { cli_repl_fsm }
}
```
