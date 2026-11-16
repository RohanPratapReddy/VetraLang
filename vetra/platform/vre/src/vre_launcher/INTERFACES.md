# vre_launcher: interfaces and conventions

Facade `../vre_launcher.vtra`, parts in this folder. Import `$import: $vr::vre_launcher;`. Level `$lang: 2;`.

## Names

`options`: `VreArgs` (mode, seen bit set, per slot value and count, target, app_args), `VRE_MODE_*`, the flag table (`vre_flag_row`: 44 flags with kind v, r or b), `vre_flag_slot`, `vre_parse(&args)` over `args.text` (one argument per line), `vre_arg`, `vre_arg_given`, `vre_arg_nth` (repeatable flags), `vre_flag_check` (value rules), `vre_args_init`.
`env`: `vre_envmap_row` (variable to flag), `vre_env_apply(env, &args)`, `vre_launch_parse(env, argv, scratch, &args)` (runtime options, then the command line, then the environment), `vre_child_env`, `vre_launch_exit(status, program_result, signo, &origin)`.

## Rules

* Precedence: explicit flag over environment over default. `VETRA_RUNTIME_OPTIONS` is placed after the subcommand and before the command line arguments; the command line is parsed over it, so an explicit flag wins (a flag twice inside one source is a bad flag).
* Unknown flags are never ignored; `--` ends flag parsing; `--flag=value` and `--flag value` are both accepted; `-j`, `-C`, `-q`, `-v`, `-vv` are the short forms.
* Exit status of a launch: a signal gives 128 plus its number, a launcher status maps through `vre_exit_of`, a program result keeps its low 8 bits; the origin (program, launcher, signal) is returned for `--json`.
