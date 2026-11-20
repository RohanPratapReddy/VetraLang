# COMMAND-LINE ARGUMENT LIBRARY SPECIFICATION ($std::cli_args)

- **NOTE**: Covers the public variables, functions and classes of Python `argparse`, `optparse` and `getopt`. Conventions follow `$xxx`; identifiers are snake_case without digits or hyphens. Python class names stay UpperCamel `$cls`/`$struct`.
- **NOTE (float gate)**: `type=float` conversion (`ARG_FLOAT`) is available only behind the float gate; until then it returns `ERR_CLI_ARGS_TYPE_UNAVAILABLE`.
- **NOTE (execution classes)**: all parsing, formatting and usage rendering is `COMPUTE`; `FileType` opening and `parse_args` printing to a stream are `ASYNC` on the I/O call only.

## 1. Purpose and dependencies

Declarative argument parsing for Vetra programs. Layers on the CLI developer-tool library `devtools-cli` (command trees, completion, help styling): `cli_args` supplies the parser model and `devtools-cli` renders and dispatches it.

| Depends on | Used for |
| :--- | :--- |
| `devtools-cli` (std/devtools) | styled help, completion script generation, subcommand dispatch |
| `std-strings-and-format-library.md`, `std-string-methods-library.md` | `%(prog)s` style help formatting, wrapping |
| `std-io-library.md` | `FileType`, `TextIO` for help and errors |
| `std-fs-library.md` | `fromfile_prefix_chars` argument files |
| `std-regex-library.md` | option name and negative-number matching |
| `sys_runtime` (planned) | `argv`, `exit` |

## 2. `argparse` variables and constants

| Python | Vetra | Type | Notes |
| :--- | :--- | :--- | :--- |
| `SUPPRESS` | `SUPPRESS` | `str` = `"==SUPPRESS=="` | hides help or default |
| `OPTIONAL` | `OPTIONAL` | `str` = `"?"` | nargs |
| `ZERO_OR_MORE` | `ZERO_OR_MORE` | `"*"` | |
| `ONE_OR_MORE` | `ONE_OR_MORE` | `"+"` | |
| `PARSER` | `PARSER` | `"A..."` | subparser nargs |
| `REMAINDER` | `REMAINDER` | `"..."` | |
| `_UNRECOGNIZED_ARGS_ATTR` | `UNRECOGNIZED_ARGS_ATTR` | `str` | `"_unrecognized_args"` |
| `__all__`, `__version__` | export list; `LIBRARY_VERSION` | | |
| `_AttributeHolder`, `_copy_items`, `_get_action_name`, `_` (gettext) | `AttributeHolder`, `copy_items`, `get_action_name`, `tr` | | `AttributeHolder` public base; the others are helper functions exposed for custom actions |

## 3. `argparse` functions

| Python | Vetra | Signature |
| :--- | :--- | :--- |
| `argparse.ArgumentParser(...)` | `ArgumentParser::new` | see 4.1 |
| `_get_action_name(argument)` | `get_action_name` | `(Option[Action] a) -> Option[str]` |
| `_copy_items(items)` | `copy_items` | `(T[] items) -> T[]` |
| (module-level `parse_args` absent) | `parse_args` convenience | `(ArgumentParser p, Option[str[]] args) -> Result[Namespace, CliArgsError]` helper over the method |

## 4. `argparse` classes

### 4.1 `ArgumentParser` (`$cls`, derives `ArgumentContainer`)

Constructor `ArgumentParser(prog=None, usage=None, description=None, epilog=None, parents=[], formatter_class=HelpFormatter, prefix_chars='-', fromfile_prefix_chars=None, argument_default=None, conflict_handler='error', add_help=True, allow_abbrev=True, exit_on_error=True, suggest_on_error=False, color=False)` mapped to `ParserConfig` struct with the same fields snake_case (`formatter_class` is a `$type_id` of a `HelpFormatter` subtype). Attributes: `prog`, `usage`, `description`, `epilog`, `formatter_class`, `fromfile_prefix_chars`, `add_help`, `allow_abbrev`, `exit_on_error`, `suggest_on_error`, `color`, `prefix_chars`, `argument_default`, `conflict_handler`, `_positionals`, `_optionals`, `_subparsers` -> `positionals_group`, `optionals_group`, `subparsers_action` (read only).

| Method | Signature | Notes |
| :--- | :--- | :--- |
| `add_argument` | `(ArgumentSpec spec) -> Result[Action, CliArgsError]` | `ArgumentSpec` fields: `name_or_flags (str[]), action, nargs, const, default, type, choices, required, help, metavar, dest, version, deprecated` |
| `add_argument_group` | `(Option[str] title, Option[str] description, Option[str] prefix_chars, Option[str] argument_default, Option[str] conflict_handler) -> ArgumentGroup` | |
| `add_mutually_exclusive_group` | `(bool required) -> MutuallyExclusiveGroup` | |
| `add_subparsers` | `(SubparsersSpec spec) -> Result[SubParsersAction, CliArgsError]` | fields `title, description, prog, action, dest, required, help, metavar, parser_class`; second call `ERR_CLI_ARGS_SUBPARSERS_TWICE` |
| `parse_args` | `(Option[str[]] args, Option[Namespace] namespace) -> Result[Namespace, CliArgsError]` | unrecognized arguments `ERR_CLI_ARGS_UNRECOGNIZED` |
| `parse_known_args` | `(Option[str[]] args, Option[Namespace] ns) -> Result[(Namespace, str[]), CliArgsError]` | |
| `parse_intermixed_args` | same as `parse_args` | positionals may interleave |
| `parse_known_intermixed_args` | same as `parse_known_args` | |
| `set_defaults` | `(Map[str, Any] kw) -> $void` | |
| `get_default` | `(str dest) -> Option[Any]` | |
| `print_usage` / `print_help` | `(Option[TextIO] file) -> $handle[Result[$void, CliArgsError]]` | |
| `format_usage` / `format_help` | `() -> str` | |
| `convert_arg_line_to_args` | `(str line) -> str[]` | override hook, default one arg per line |
| `exit` | `(int32 status, Option[str] message) -> $never` | |
| `error` | `(str message) -> $never` | prints usage and exits with code 2 |
| `register` | `(str registry_name, str value, Any obj) -> $void` | registries `action`, `type` |
| `_get_formatter` | `get_formatter() -> HelpFormatter` | public here |
| `_get_kwargs`, `_get_args` (from `AttributeHolder`) | `get_kwargs`, `get_args` | |
| `_get_optional_actions`, `_get_positional_actions` | `get_optional_actions`, `get_positional_actions` | `Action[]` |
| `_add_action`, `_remove_action`, `_add_container_actions`, `_get_positional_kwargs`, `_get_optional_kwargs`, `_pop_action_class`, `_get_handler`, `_check_conflict`, `_handle_conflict_error`, `_handle_conflict_resolve`, `_registry_get`, `_get_values`, `_get_value`, `_check_value`, `_get_nargs_pattern`, `_match_argument`, `_match_arguments_partial`, `_parse_optional`, `_get_option_tuples`, `_parse_known_args`, `_read_args_from_files`, `_get_formatter`, `_print_message`, `_check_value`, `_get_values`, `_get_value`, `_get_nargs_pattern` | internal; the matching algorithm (partial regex over option-string pattern characters `A` and `O`) is the same, exposed only through the public methods; subclass hooks are `convert_arg_line_to_args`, `parse_args` and `error` |

Behaviour of `exit_on_error=false`: `error` returns `Err(ERR_CLI_ARGS_PARSE)` through the `Result` instead of exiting. Abbreviations obey `allow_abbrev`; ambiguity `ERR_CLI_ARGS_AMBIGUOUS_OPTION`; `suggest_on_error` appends nearest names (edit distance at most 2).

### 4.2 `ArgumentContainer` (`_ActionsContainer`), `ArgumentGroup` (`_ArgumentGroup`), `MutuallyExclusiveGroup` (`_MutuallyExclusiveGroup`)

Shared attributes: `description`, `argument_default`, `prefix_chars`, `conflict_handler`, `_registries`, `_actions` -> `actions`, `_option_string_actions` -> `option_string_actions`, `_action_groups` -> `action_groups`, `_mutually_exclusive_groups` -> `mutually_exclusive_groups`, `_defaults` -> `defaults`, `_negative_number_matcher`, `_has_negative_number_optionals`. `ArgumentGroup`: `title`, `_group_actions` -> `group_actions`, `add_argument`, `add_argument_group`, `add_mutually_exclusive_group` (nested groups deprecated, rejected with `ERR_CLI_ARGS_NESTED_GROUP`). `MutuallyExclusiveGroup`: `required`, `_container`; `add_argument` rejects `required` options and positionals that are not `nargs="?"`/`"*"` (`ERR_CLI_ARGS_BAD_EXCLUSIVE_MEMBER`).

### 4.3 `Namespace` (`$cls`, derives `AttributeHolder`)

| Member | Vetra | Notes |
| :--- | :--- | :--- |
| `Namespace(**kwargs)` | `Namespace::new(Map[str, Any] kw)` | dynamic attribute store |
| attribute get/set | `get(str name) -> Option[Any]`, `set(str name, Any v)` | typed access through `get_as[T](name) -> Result[T, CliArgsError]` |
| `__contains__` | `$contains(str key) -> bool` | |
| `__eq__` | `$eq` | |
| `__repr__` | `$repr` | `Namespace(a=1, b='x')` |
| `_get_kwargs`, `_get_args` | `get_kwargs`, `get_args` | |
| `vars(ns)` | `to_map() -> Map[str, Any]` | |
| `delattr` | `remove(str name) -> bool` | |

### 4.4 `Action` and built-in actions

`Action(option_strings, dest, nargs=None, const=None, default=None, type=None, choices=None, required=False, help=None, metavar=None, deprecated=False)`. Attributes: `option_strings`, `dest`, `nargs`, `const`, `default`, `type`, `choices`, `required`, `help`, `metavar`, `deprecated`. Methods: `__call__` -> `$call(ArgumentParser parser, Namespace ns, Any values, Option[str] option_string) -> Result[$void, CliArgsError]`, `format_usage() -> str`, `_get_kwargs` -> `get_kwargs`, `_get_args` -> `get_args`.

| Class | Action string | Extra constructor fields | Behaviour |
| :--- | :--- | :--- | :--- |
| `_StoreAction` -> `StoreAction` | `store` | | stores value, `nargs=0` rejected (`ERR_CLI_ARGS_BAD_NARGS`) |
| `_StoreConstAction` -> `StoreConstAction` | `store_const` | `const` | |
| `_StoreTrueAction` -> `StoreTrueAction` | `store_true` | `default=false` | |
| `_StoreFalseAction` -> `StoreFalseAction` | `store_false` | `default=true` | |
| `_AppendAction` -> `AppendAction` | `append` | | list accumulate; copies default |
| `_AppendConstAction` -> `AppendConstAction` | `append_const` | `const` | |
| `_CountAction` -> `CountAction` | `count` | | `default=none`, add one per occurrence |
| `_HelpAction` -> `HelpAction` | `help` | | prints help, exits 0 |
| `_VersionAction` -> `VersionAction` | `version` | `version` | prints version to stdout, exits 0 |
| `_ExtendAction` -> `ExtendAction` | `extend` | | extends list |
| `BooleanOptionalAction` | `boolean_optional` | | registers `--x` and `--no-x`; `$call` sets true/false by prefix; `type`, `choices`, `metavar` not allowed (`ERR_CLI_ARGS_BAD_NARGS`); `format_usage` returns `--x | --no-x` |
| `_SubParsersAction` -> `SubParsersAction` | `parsers` | `option_strings, prog, parser_class, dest=SUPPRESS, required=False, help=None, metavar=None` | members `_prog_prefix`, `_parser_class`, `_name_parser_map` -> `name_parser_map`, `_choices_actions` -> `choices_actions`, `_deprecated`; `add_parser(name, **kw) -> Result[ArgumentParser, CliArgsError]` (`help`, `aliases`, `deprecated`), `_get_subactions` -> `get_subactions`, `$call` selects the parser by `values[0]` (`ERR_CLI_ARGS_UNKNOWN_SUBCOMMAND`) and parses remaining args into a sub-namespace merged into the parent |
| `_SubParsersAction._ChoicesPseudoAction` | `ChoicesPseudoAction` | `(name, aliases, help)` | help listing only |
| `_ExtendAction` | see above | | |
| user actions | | | implement the `Action` trait (`$call`, optional `format_usage`); register with `register("action", "name", obj)` |

### 4.5 Types

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `type=callable` | `ArgType` = `$fn(str) -> Result[Any, CliArgsError]` | |
| `int`, `float`, `str`, `bool`-like | `ARG_INT`, `ARG_UINT`, `ARG_FLOAT` (float gate), `ARG_STR`, `ARG_BOOL` | conversion failure `ERR_CLI_ARGS_INVALID_VALUE` |
| `FileType(mode='r', bufsize=-1, encoding=None, errors=None)` | `FileType` `$cls`; `$call(str s) -> Result[TextIO|BinaryIO, CliArgsError]`; `"-"` is stdin or stdout; `$repr` | deprecated; kept; mode fields `mode, bufsize, encoding, errors` |
| `ArgumentTypeError` | `ArgumentTypeError` `$struct { str message }`, converted to `ERR_CLI_ARGS_INVALID_VALUE` with the message | |
| `ArgumentError(argument, message)` | `ArgumentError` `$struct { Option[Action] argument; str message; str argument_name }`; `$str` prefixes `argument <name>: ` | raised in parsing, reported by `error` |
| `Namespace` | 4.3 | |

### 4.6 Formatters

| Class | Members |
| :--- | :--- |
| `HelpFormatter(prog, indent_increment=2, max_help_position=24, width=None, color=False)` | `_Section` -> `Section(formatter, parent, heading)` with `format_help`; `_indent_increment`, `_max_help_position`, `_width`, `_current_indent`, `_level`, `_action_max_length`, `_root_section`, `_current_section`, `_whitespace_matcher`, `_long_break_matcher` (fields kept snake_case without underscore: `indent_increment`, `max_help_position`, `width`, `current_indent`, `level`, `action_max_length`); methods `_indent` -> `indent()`, `_dedent` -> `dedent()`, `_add_item` -> `add_item(func, args)`, `start_section(heading)`, `end_section()`, `add_text(text)`, `add_usage(usage, actions, groups, prefix)`, `add_argument(action)`, `add_arguments(actions)`, `format_help() -> str`, `_join_parts`, `_format_usage`, `_format_actions_usage`, `_format_text`, `_format_action`, `_format_action_invocation`, `_metavar_formatter`, `_format_args`, `_expand_help`, `_iter_indented_subactions`, `_split_lines`, `_fill_text`, `_get_help_string`, `_get_default_metavar_for_optional`, `_get_default_metavar_for_positional` -> `join_parts`, `format_usage_text`, `format_actions_usage`, `format_text`, `format_action`, `format_action_invocation`, `metavar_formatter`, `format_args`, `expand_help`, `iter_indented_subactions`, `split_lines`, `fill_text`, `get_help_string`, `get_default_metavar_for_optional`, `get_default_metavar_for_positional` (overridable hooks) |
| `RawDescriptionHelpFormatter` | overrides `fill_text` (keeps line breaks) |
| `RawTextHelpFormatter` | overrides `split_lines` and `fill_text` |
| `ArgumentDefaultsHelpFormatter` | overrides `get_help_string` to append `(default: %(default)s)` when absent |
| `MetavarTypeHelpFormatter` | overrides default metavars with `type` name |
| `_ColoredHelpFormatter`-style output | `color` flag; follows `NO_COLOR`/`FORCE_COLOR` |

Help format specifiers: `%(prog)s`, `%(default)s`, `%(type)s`, `%(choices)s`, `%(metavar)s`, `%(dest)s`, `%(const)s`, `%(nargs)s`, `%(required)s`, `%(help)s`, `%%`.

## 5. `optparse`

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `SUPPRESS_HELP`, `SUPPRESS_USAGE` | `SUPPRESS_HELP`, `SUPPRESS_USAGE` | `str` constants |
| `NO_DEFAULT` | `NO_DEFAULT` | tuple sentinel `("NO", "DEFAULT")` |
| `make_option` | `make_option(OptionSpec spec) -> Result[Option, CliArgsError]` | |
| `check_choice`, `check_builtin` | `check_choice`, `check_builtin` | option type checkers |
| `isbasestring` | not exposed | removed |
| `OptParseError` | `OptParseError` `$struct { str msg }` base | `__str__` -> `$str` |
| `OptionError` | `(msg, option)`; `option_id` | |
| `OptionConflictError`, `OptionValueError`, `BadOptionError(opt_str)`, `AmbiguousOptionError(opt_str, possibilities)` | `$struct`s, band names `ERR_CLI_ARGS_OPT_CONFLICT`, `ERR_CLI_ARGS_OPT_VALUE`, `ERR_CLI_ARGS_OPT_BAD`, `ERR_CLI_ARGS_OPT_AMBIGUOUS` | |
| `Values(defaults=None)` | `Values` `$cls`: `get`, `set`, `ensure_value(attr, value)`, `_update_careful` -> `update_careful(dict)`, `_update_loose` -> `update_loose(dict)`, `_update(dict, mode)` -> `update`, `read_module(modname, mode)` and `read_file(filename, mode)` (decision: not provided, would execute code; use `cli_args` typed config), `$repr`, `$eq`, `$contains` | |
| `Option(*opts, **attrs)` | `Option` `$cls`: attributes `ATTRS` (`action type dest default nargs const choices callback callback_args callback_kwargs help metavar`), `ACTIONS` (`store store_const store_true store_false append append_const count callback help version`), `STORE_ACTIONS`, `TYPED_ACTIONS`, `ALWAYS_TYPED_ACTIONS`, `CONST_ACTIONS`, `TYPES` (`string int long float complex choice`; complex kept as numeric complex gate), `TYPE_CHECKER`, `_short_opts` -> `short_opts`, `_long_opts` -> `long_opts`; methods `_check_opt_strings`, `_set_opt_strings`, `_set_attrs`, `_check_action`, `_check_type`, `_check_choice`, `_check_dest`, `_check_const`, `_check_nargs`, `_check_callback` (internal validation, errors `ERR_CLI_ARGS_OPT_VALUE`), `get_opt_string() -> str`, `check_value(opt, value)`, `convert_value(opt, value)`, `process(opt, value, values, parser)`, `take_action(action, dest, opt, value, values, parser)`, `takes_value() -> bool`, `__str__` -> `$str` | |
| `OptionContainer` | `option_class`, `conflict_handler`, `description`, `_short_opt`, `_long_opt`, `defaults`, `option_list`; `_create_option_mappings`, `_share_option_mappings` (internal); `set_conflict_handler`, `set_description`, `get_description`, `destroy`, `_check_conflict`, `add_option(...)`, `add_options(list)`, `get_option(opt_str)`, `has_option(opt_str)`, `remove_option(opt_str)`, `format_option_help(formatter)`, `format_description(formatter)`, `format_help(formatter)` | |
| `OptionGroup(parser, title, description=None)` | `OptionGroup` `$cls`: `title`, `parser`, `set_title`, `destroy`, `format_help` | |
| `OptionParser(usage=None, option_list=None, option_class=Option, version=None, conflict_handler='error', description=None, formatter=None, add_help_option=True, prog=None, epilog=None)` | `OptionParser` `$cls`: attributes `usage`, `prog`, `version`, `allow_interspersed_args`, `process_default_values`, `formatter`, `epilog`, `option_groups`, `values`, `largs`, `rargs`, `standard_option_list`; methods `_create_option_list`, `_populate_option_list`, `_init_parsing_state`, `destroy`, `set_usage`, `enable_interspersed_args`, `disable_interspersed_args`, `set_process_default_values`, `set_default`, `set_defaults`, `_get_all_options`, `get_default_values`, `add_option_group`, `get_option_group`, `get_option` / `has_option` / `remove_option`, `parse_args(args=None, values=None) -> Result[(Values, str[]), CliArgsError]`, `check_values`, `_process_args`, `_match_long_opt`, `_process_long_opt`, `_process_short_opts`, `get_prog_name`, `expand_prog_name`, `get_description`, `exit`, `error`, `get_usage`, `print_usage`, `get_version`, `print_version`, `format_option_help`, `format_epilog`, `format_help`, `print_help` | |
| `HelpFormatter(indent_increment, max_help_position, width, short_first)` | `OptHelpFormatter` base: `parser`, `indent_increment`, `help_position`, `max_help_position`, `current_indent`, `level`, `help_width`, `width`, `short_first`, `default_tag`, `option_strings`, `_short_opt_fmt`, `_long_opt_fmt`, `NO_DEFAULT_VALUE`; methods `set_parser`, `set_short_opt_delimiter`, `set_long_opt_delimiter`, `indent`, `dedent`, `format_usage` (abstract), `format_heading` (abstract), `format_description`, `format_epilog`, `expand_default`, `format_option`, `store_option_strings`, `format_option_strings`; `IndentedHelpFormatter`, `TitledHelpFormatter`; `_parse_num`, `_parse_int`, `_parse_float`, `_parse_complex` -> `parse_num`, `parse_int` (`0x`, `0b`, `0o`, `0` prefixes), `parse_float` | |
| `_match_abbrev(s, wordmap)` | `match_abbrev` | `(str s, Map[str, T] wordmap) -> Result[str, CliArgsError]` | |
| `_` / `gettext` | `tr` | |

## 6. `getopt`

| Python | Vetra | Signature | Notes |
| :--- | :--- | :--- | :--- |
| `getopt(args, shortopts, longopts=[])` | `getopt` | `(str[] args, str shortopts, str[] longopts) -> Result[((str, str)[], str[]), CliArgsError]` | stops at first non-option; `ERR_CLI_ARGS_GETOPT` |
| `gnu_getopt(args, shortopts, longopts=[])` | `gnu_getopt` | same | interleaves; leading `+` in shortopts or env `POSIXLY_CORRECT` = stop at first non-option |
| `do_longs`, `long_has_args`, `do_shorts`, `short_has_arg` | `do_longs`, `long_has_args`, `do_shorts`, `short_has_arg` | public helpers | |
| `GetoptError(msg, opt='')` | `GetoptError` `$struct { str msg; str opt }` | `ERR_CLI_ARGS_GETOPT` | |
| `error` | alias `GetoptError` | | |
| gettext `_` | `tr` | | |

## 7. Error band and names

Band `E14630..E14659` (**PENDING**; request `R13-CLI-01`). Enum `CliArgsError : uint16`:

| Name | Number | Meaning |
| :--- | :--- | :--- |
| `ERR_CLI_ARGS_PARSE` | PENDING | generic parse failure (also `exit_on_error=false` path) |
| `ERR_CLI_ARGS_UNRECOGNIZED` | PENDING | extra args in `parse_args` |
| `ERR_CLI_ARGS_REQUIRED_MISSING` | PENDING | required option or positional missing |
| `ERR_CLI_ARGS_INVALID_VALUE` | PENDING | `type` conversion failed |
| `ERR_CLI_ARGS_INVALID_CHOICE` | PENDING | value not in `choices` |
| `ERR_CLI_ARGS_EXPECTED_ARGUMENT` | PENDING | option needs value |
| `ERR_CLI_ARGS_AMBIGUOUS_OPTION` | PENDING | abbreviation ambiguous |
| `ERR_CLI_ARGS_CONFLICT` | PENDING | option string registered twice |
| `ERR_CLI_ARGS_BAD_NARGS` | PENDING | invalid `nargs` for action |
| `ERR_CLI_ARGS_BAD_DEST` | PENDING | missing `dest` for positional with flags |
| `ERR_CLI_ARGS_BAD_EXCLUSIVE_MEMBER` | PENDING | required member in exclusive group |
| `ERR_CLI_ARGS_EXCLUSIVE_CONFLICT` | PENDING | two members of a group given |
| `ERR_CLI_ARGS_NESTED_GROUP` | PENDING | nested groups |
| `ERR_CLI_ARGS_SUBPARSERS_TWICE` | PENDING | second `add_subparsers` |
| `ERR_CLI_ARGS_UNKNOWN_SUBCOMMAND` | PENDING | subcommand not registered |
| `ERR_CLI_ARGS_BAD_ACTION` | PENDING | unknown action string |
| `ERR_CLI_ARGS_TYPE_UNAVAILABLE` | PENDING | float or complex without gate |
| `ERR_CLI_ARGS_FILE_OPEN` | PENDING | `FileType` open failed, argument file unreadable |
| `ERR_CLI_ARGS_BAD_FORMAT` | PENDING | help `%(...)s` expansion failed |
| `ERR_CLI_ARGS_GETOPT` | PENDING | `GetoptError` |
| `ERR_CLI_ARGS_OPT_CONFLICT`, `ERR_CLI_ARGS_OPT_VALUE`, `ERR_CLI_ARGS_OPT_BAD`, `ERR_CLI_ARGS_OPT_AMBIGUOUS` | PENDING | `optparse` families |

`error` exit status is 2 and the message form is `<usage>\n<prog>: error: <message>` exactly as Python.

## 8. Decisions

| Item | Decision |
| :--- | :--- |
| `Values.read_module`, `read_file` | not provided (executes code) |
| `argparse` `_` gettext hooks | map to `tr` of `text_locale` when present, identity otherwise |
| `argparse` private matching methods | internal; regex algorithm preserved |
| `optparse` | kept for source compatibility; documented as deprecated, new code uses `ArgumentParser` |
| `type=float`, `complex` | gated |
| `dest` and attributes with dashes | `-` becomes `_` as in Python; Vetra identifiers allow no hyphens so `Namespace` keys are always snake_case |
| `devtools-cli` integration | `ArgumentParser` can export a `CommandSpec` consumed by `devtools-cli` for completion and man pages; reverse import supported |

## 9. Examples

```vetra
$import: $std::cli_args;
$fn:"main"() -> Result[$void, CliArgsError] {
    $var: $mut ArgumentParser p <- ArgumentParser::new(ParserConfig { prog: "tool", description: "demo" });
    p.add_argument(ArgumentSpec { name_or_flags: ["--verbose", "-v"], action: "count", default: Option::Some(0) })?;
    p.add_argument(ArgumentSpec { name_or_flags: ["--color"], action: "boolean_optional" })?;
    $var: $mut SubParsersAction sp <- p.add_subparsers(SubparsersSpec { dest: "cmd", required: true })?;
    $var: $mut ArgumentParser build <- sp.add_parser("build", ParserConfig {})?;
    build.add_argument(ArgumentSpec { name_or_flags: ["target"], nargs: "+" })?;
    $var: Namespace ns <- p.parse_args(Option::None, Option::None)?;
    $ret Ok($void);
}
```

## 10. Test list

| Area | Cases |
| :--- | :--- |
| actions | each of 11 built-in actions incl. `boolean_optional`, `extend`, `count`, `version`, `help`; custom `Action` registration |
| nargs | `None`, int, `?`, `*`, `+`, `A...`, `...` with options between |
| options | prefix chars, abbreviations on/off, ambiguity, negative-number handling, `--` terminator, `fromfile_prefix_chars`, `parents`, conflict handlers `error` and `resolve` |
| groups | argument groups, exclusive groups required and not, nested rejection |
| subparsers | aliases, `deprecated`, `dest`, nested subparsers, namespace merge, `set_defaults` precedence |
| namespace | get/set/contains/eq/repr/to_map |
| formatters | all four formatter classes, width and help position, `%(...)s` expansion, usage wrapping, metavars tuple, `SUPPRESS`, color on/off |
| types | `FileType` `-`, `ArgumentTypeError`, `ArgumentError` text, choices |
| intermixed | `parse_intermixed_args`, `parse_known_intermixed_args` |
| optparse | option attrs table, groups, callbacks, `Values` update modes, `parse_int` prefixes, formatters, `version` |
| getopt | `getopt`, `gnu_getopt`, `+` prefix, `POSIXLY_CORRECT`, long option abbreviations and `=` |
| errors | every `ERR_CLI_ARGS_*`; exit status 2 and message text |


## Additional source libraries: cli framework (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `prompt-toolkit` | interactive prompts, completion, key bindings | interactive shell module (line editing, completion) |
| `cobra` | command tree and flag framework for Go | subcommand trees of the cli args module |
