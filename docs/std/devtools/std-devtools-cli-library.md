# STANDARD COMMAND LINE INTERFACE (CLI) DEVELOPMENT TOOLS LIBRARY ($std::devtools::cli)

- **NOTE**: This specification defines **`$std::devtools::cli`** (a member module of the [`std-devtools`](std-devtools-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.devtools.cli" get .`).
- **NOTE**: Provides exhaustive Command Line Interface tooling: declarative `$@Cli` / `$@Command` / `$@Arg` / `$@Subcommand` derive decorators & runtime `CommandBuilder` parser, POSIX short/GNU long/negatable/variadic flags, nested subcommands & `ArgGroup` constraints, Damerau–Levenshtein typo suggestions, layered `CLI > Env > LocalConfig > UserConfig > Default` config precedence, auto-wrapped `--help` + `roff`/`mdoc` Manpage + Markdown docs generators, native shell completions (`bash`, `zsh`, `fish`, `powershell`, `nushell`, `elvish`), `NO_COLOR`/TTY/CI detection, rich ANSI `Table` / `Tree` / `$tc`-backed `MultiProgress` / `Spinner` / Myers `DiffPrinter` / `Pager`, interactive Prompts (`Input`, `Password`, `Confirm`, `Select`, `MultiSelect`, `FuzzySelect`, `Editor`), full `ReplEditor` (Vi/Emacs, persistent history, live syntax highlighting), and standardized `sysexits` + dual `--format json|yaml|table` reporting.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. PARSER ENGINE & DECLARATIVE `$@Cli` DERIVE DECORATORS (`cli::parser`)

## 1. Derive Decorators (`$@Cli`, `$@Command`, `$@Arg`, `$@Subcommand`)

```vetra
# Decorators auto-generate `parse_env()`, `parse_from($list<string>)`, and `command_spec()`
$@Cli(name <- "mytool", version <- "2.1.0", about <- "Unified build & deploy CLI")
$struct: DeployCli {
    $@Arg(short <- 'v', long <- "verbose", action <- "count")
    u8 verbosity;

    $@Arg(long <- "color", default <- "auto", possible_values <- ["auto", "always", "never"])
    string color_mode;

    $@Arg(short <- 'j', long <- "jobs", env <- "MYTOOL_JOBS", range <- "1..=128")
    Option<u16> parallel_jobs;

    $@Arg(long <- "dry-run", negatable <- true) # Generates both --dry-run and --no-dry-run
    bool dry_run;

    $@Subcommand
    DeploySubcommand subcommand;
}
```

## 2. Dynamic Builder API, Value Validators, `ArgGroup` & Typo Matcher

```vetra
$enum: ArgAction { Set, Append, SetTrue, SetFalse, Count, Help, Version }

$enum: ValueTypeSpec { AnyString, IntRange(i64 min, i64 max), FloatRange(float64 min, float64 max), PathExists, Enum($list<string> choices), RegexMatch(string pattern), DurationStr, SocketAddr }

$struct: ArgDef {
    string id;
    Option<char> short_name;
    Option<string> long_name;
    Option<string> env_var;
    ArgAction action;
    ValueTypeSpec validator;
    bool required;
    bool global;               # Propagates down into nested subcommands
    Option<string> default_val;
    $list<string> conflicts_with;
    $list<string> requires;
    string help_text;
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

    $fn:"get_one"($self_ref, string id) -> Option<string>;
    $fn:"get_count"($self_ref, string id) -> u32;
    $fn:"get_flag"($self_ref, string id) -> bool;
}

$class: "CommandBuilder" {
    $fn:"new"(string name) -> CommandBuilder;
    $fn:"version"($self, string semver) -> CommandBuilder;
    $fn:"about"($self, string desc) -> CommandBuilder;
    $fn:"arg"($self, ArgDef a) -> CommandBuilder;
    $fn:"group"($self, ArgGroup g) -> CommandBuilder;
    $fn:"subcommand"($self, CommandBuilder sub) -> CommandBuilder;
    $fn:"parse_args"($self_ref, $list<string> argv) -> Result[ParsedMatches, Diagnostic];
    $fn:"suggest_typo"(string unknown_token, $list<string> candidates) -> Option<string>; # Damerau-Levenshtein
}
```

---

# 2. LAYERED CONFIG, HELP, MANPAGES & SHELL COMPLETIONS (`cli::config`, `cli::docs`)

```vetra
$enum: ShellKind { Bash, Zsh, Fish, PowerShell, Nushell, Elvish }

@error_band("E13620..E13649", discr: "external")
$enum: ExitCode {
    OK          <- 0,
    GENERAL_ERR <- 1,
    USAGE       <- 64, # sysexits EX_USAGE
    DATAERR     <- 65, # EX_DATAERR
    NOINPUT     <- 66, # EX_NOINPUT
    UNAVAILABLE <- 69, # EX_UNAVAILABLE
    SOFTWARE    <- 70, # EX_SOFTWARE
    CANTCREAT   <- 73, # EX_CANTCREAT
    IOERR       <- 74, # EX_IOERR
    TEMPFAIL    <- 75, # EX_TEMPFAIL
    NOPERM      <- 77, # EX_NOPERM
    CONFIG      <- 78  # EX_CONFIG
}

$class: "LayeredConfig" {
    # Resolves with strict priority: CliFlag > EnvVar > ProjectFile (.toml/.yaml) > UserConfig > Default
    $fn:"resolve"(string app_name, &ParsedMatches matches, Option<string> project_cfg_path) -> Result[$map<string, string>, string];
}

$class: "CliDocGen" {
    $fn:"render_help_ansi"(&CommandBuilder cmd, u16 terminal_cols) -> string;
    $fn:"generate_manpage_roff"(&CommandBuilder cmd, u8 section) -> string;
    $fn:"generate_markdown_reference"(&CommandBuilder cmd) -> string;
    $fn:"generate_shell_completion"(&CommandBuilder cmd, ShellKind shell) -> string;
}
```

---

# 3. RICH OUTPUT, MULTI-PROGRESS, DIFFS, PAGER & PROMPTS (`cli::rich`, `cli::prompt`)

## 1. Environment-Aware Styling, Tables, Trees, Progress & Diffs

```vetra
$struct: TerminalEnv {
    bool is_stdout_tty;
    bool is_stderr_tty;
    bool no_color_env;       # Respects NO_COLOR and TERM=dumb
    bool truecolor_supported;
    bool is_ci_runner;
    u16 width_cols;

    $fn:"detect"() -> TerminalEnv;
}

$enum: OutputFormat { HumanTable, JsonCompact, JsonPretty, Yaml, Csv }

$class: "CliTable" {
    $fn:"new"($list<string> headers) -> CliTable;
    $fn:"add_row"(&mut $self, $list<string> cells) -> void;
    $fn:"set_border_unicode"(&mut $self, bool rounded) -> void;
    $fn:"render_formatted"($self_ref, OutputFormat fmt) -> string;
}

$class: "ProgressBar" {
    $fn:"new"(u64 total_units, string template_str) -> ProgressBar;
    $fn:"inc"(&$self, u64 delta) -> void;      # Atomic lock-free update safe across $tc worker pools
    $fn:"set_message"(&$self, string msg) -> void;
    $fn:"eta_seconds"($self_ref) -> float64;
    $fn:"throughput_per_sec"($self_ref) -> float64;
    $fn:"finish_with_message"(&$self, string msg) -> void;
}

$class: "MultiProgress" {
    $fn:"new"() -> MultiProgress;
    $fn:"add_bar"(&mut $self, ProgressBar bar) -> u32;
    $fn:"add_spinner"(&mut $self, string label, $list<string> frames) -> u32;
}

$class: "DiffPrinter" {
    $fn:"unified_color"(string old_label, string new_label, string old_text, string new_text, u16 context_lines) -> string;
    $fn:"side_by_side"(string old_text, string new_text, u16 terminal_width) -> string;
}

$fn:"open_pager"(string content, string fallback_pager) -> Result[void, string];
```

## 2. Interactive Prompts (`Input`, `Password`, `Confirm`, `Select`, `MultiSelect`, `FuzzySelect`)

```vetra
$class: "Prompt" {
    $fn:"input"(string label, Option<string> default_val, $fn(string) -> Result[void, string] validate) -> Result[string, string];
    $fn:"password"(string label, bool show_asterisks) -> Result[string, string];
    $fn:"confirm"(string label, bool default_yes) -> Result[bool, string];
    $fn:"select"(string label, $list<string> options, u32 default_idx) -> Result[u32, string];
    $fn:"multi_select"(string label, $list<string> options, $list<u32> defaults) -> Result[$list<u32>, string];
    $fn:"fuzzy_select"(string label, $list<string> options) -> Result[u32, string];
    $fn:"edit_in_external_editor"(string initial_text, string extension) -> Result[string, string];
}
```

---

# 4. LINE EDITOR & INTERACTIVE `REPL` (`cli::repl`)

```vetra
$enum: EditMode { Emacs, ViInsert, ViNormal }

$struct: $state_repl_reading    { string current_line; u32 cursor_byte; }
$struct: $state_repl_completing { string prefix; $list<string> candidates; u32 active_idx; }
$struct: $state_repl_history_s  { string reverse_search_query; Option<u32> match_idx; }
$struct: $state_repl_executing  { string submitted_cmd; u64 exec_start_ns; }

$stmac: ($name <- "cli_repl_fsm"; $model <- deterministic-finite-automaton) {
    $states: [
        $struct:$state_repl_reading, $struct:$state_repl_completing,
        $struct:$state_repl_history_s, $struct:$state_repl_executing
    ];
    $init: $struct:$state_repl_reading;
    $transition: (from: $state_repl_reading,    to: $state_repl_completing, on: tab_press);
    $transition: (from: $state_repl_reading,    to: $state_repl_history_s,  on: ctrl_r);
    $transition: (from: $state_repl_completing, to: $state_repl_reading,    on: accept_or_esc);
    $transition: (from: $state_repl_history_s,  to: $state_repl_reading,    on: accept_or_esc);
    $transition: (from: $state_repl_reading,    to: $state_repl_executing,  on: submit_complete);
    $transition: (from: $state_repl_executing,  to: $state_repl_reading,    on: command_done);
}

$class: "ReplEditor" {
    $fn:"new"(string prompt_str, EditMode mode, Option<string> history_file) -> ReplEditor;
    $fn:"set_highlighter"(&mut $self, $fn(string) -> string ansi_highlight_fn) -> void;
    $fn:"set_completer"(&mut $self, $fn(string, u32) -> $list<string> complete_fn) -> void;
    $fn:"read_line"(&mut $self) -> Result[Option<string>, string]; # None on Ctrl+D EOF
}
```

---

# 5. WORKED EXAMPLE (`CommandBuilder` + Shell Completions + Diff Test)

```vetra
at $env:$path::$default <- "std.devtools.cli" get .

$test: "cli_parser_typo_and_completions" {
    $var: CommandBuilder app <- CommandBuilder::new("regctl")
        .version("1.4.0")
        .arg(ArgDef { id: "verbose", short_name: Some('v'), long_name: Some("verbose"), action: ArgAction::Count, .. })
        .subcommand(CommandBuilder::new("flash").about("Flash target device"));

    $var: Result[ParsedMatches, Diagnostic] bad <- app.parse_args(["flsh"]);
    assert_true(bad.is_err());
    assert_eq(CommandBuilder::suggest_typo("flsh", ["flash", "build"]), Some("flash"));

    $var: string zsh_comp <- CliDocGen::generate_shell_completion(&app, ShellKind::Zsh);
    assert_true(zsh_comp.contains("#compdef regctl"));
}
```

---

# 6. MULTILINE CONTINUATION & EOF REPL STATES + UNIFIED `$export` MANIFEST

```vetra
$struct: $state_repl_multiline_cont {
    u32 unclosed_delimiter_depth;
    string accumulated_lines;
}

$struct: $state_repl_eof_exit {
    u32 history_entries_flushed;
    i32 final_exit_code;
}

$export: {
    ArgAction, ValueTypeSpec, ArgDef, ArgGroup, ParsedMatches,
    CommandBuilder, ShellKind, ExitCode, LayeredConfig, CliDocGen,
    TerminalEnv, OutputFormat, CliTable, ProgressBar, MultiProgress,
    DiffPrinter, open_pager, Prompt, EditMode, ReplEditor, cli_repl_fsm,
    $state_repl_reading, $state_repl_completing, $state_repl_history_s,
    $state_repl_executing, $state_repl_multiline_cont, $state_repl_eof_exit
};
```

---

# 7. TYPED ERROR MODEL, TREE RENDERER & EDGE CASES (`$std::devtools::cli`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `CliError` -> `@error_band("E10540..E10559")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E10540..E10559")
$enum: CliError {
    ErrUnknownFlag(string),     # Includes optional Damerau-Levenshtein suggestion
    ErrMissingRequiredArg(string),
    ErrArgGroupConflict(string, string),
    ErrInvalidValue(string, string), # (arg_id, reason)
    ErrPromptCancelled,         # User pressed Ctrl+C / Esc in Prompt
    ErrReplEof,                 # Ctrl+D on empty line
    ErrConfigParseFailed(string),
    ErrPagerSpawnFailed(string)
}

$struct: TreeNode {
    string label;
    $list<TreeNode> children;
}

$class: "CliTree" {
    $fn:"render_unicode"(TreeNode &root, bool color_enabled) -> string;
}

$fn:"cli_error_to_exit_code"(CliError err) -> ExitCode;
```

**Edge cases**:
- `CommandBuilder.parse_args` stops flag parsing at `--` and places all subsequent tokens verbatim into `ParsedMatches.trailing_passthrough` (so `-v` after `--` is passed to the child tool, not consumed).
- `TerminalEnv.detect()` disables ANSI color whenever `NO_COLOR` is non-empty, `TERM == "dumb"`, or `!is_stdout_tty` (unless `CLICOLOR_FORCE` is set).
- `Prompt.password` disables terminal echo via raw `termios` / Windows Console mode and restores echo unconditionally on `Drop` even if the user cancels with `Ctrl+C`.
- `ProgressBar.inc` uses lock-free atomics and throttles terminal redraws (default ~15–20 Hz) so calling `inc(1)` inside a tight loop across `$tc` workers never bottlenecks on stdout writes.

---

# 8. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `CommandBuilder` | yes | yes (immutable post-build) | Owns `ArgDef` & subcommand tree | `O(N)` parse (`N` argv tokens) |
| `ParsedMatches` | yes | yes | Owns parsed value map | `O(1)` `get_one` / `get_flag` |
| `ProgressBar` / `MultiProgress` | yes | yes (atomic counter + render mutex) | Shared across worker `$routine`s | `O(1)` lock-free `inc()` |
| `ReplEditor` | yes | no | Owns terminal state & history buffer | `O(L)` line highlight/complete |

---

# 9. EQUIVALENT FEATURES IN OTHER STANDARD LIBRARIES

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| CLI Parser + Derive | `getopt_long` / `CLI11` | `argparse` / `typer` / `click` | `clap` (`#[derive(Parser)]`) | `picocli` | `$@Cli`, `CommandBuilder` |
| Rich Tables / Progress | none | `rich` / `tqdm` | `indicatif` / `comfy-table` | `jline` / progressbar | `CliTable`, `ProgressBar`, `MultiProgress` |
| Interactive Prompts | none | `questionary` / `InquirerPy` | `dialoguer` / `inquire` | `JLine` | `Prompt` |
| Line Editor / REPL | `readline` / `linenoise` | `prompt_toolkit` | `rustyline` / `reedline` | `JLine 3` | `ReplEditor`, `cli_repl_fsm` |

---

# 10. PERFORMANCE & PLATFORM NOTES

- **Completion Generation**: `CliDocGen.generate_shell_completion` emits static shell scripts at build time (`0 ms` runtime overhead) or dynamic `--complete` callbacks for large subcommand trees.
- **Windows Console**: `TerminalEnv.detect()` automatically enables `ENABLE_VIRTUAL_TERMINAL_PROCESSING` on Windows 10+ consoles so ANSI colors, spinners, and `DiffPrinter` render identically to POSIX terminals.

---

# 11. TESTING & BENCHMARK GUIDANCE

- Test `CommandBuilder.parse_args` with synthetic `argv` lists covering `--`, `-vvv` count flags, `--no-dry-run` negation, `ArgGroup` mutual exclusion, and `LayeredConfig` precedence (`CLI > Env > Local > User > Default`).
- Test `ReplEditor` and `Prompt` via pseudo-TTY / `MockTerminalBackend` without requiring an interactive user.

---

# 12. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { CliError };
    $struct: { TreeNode };
    $obj: { CliTree };
    $fn: { cli_error_to_exit_code }
}
```
