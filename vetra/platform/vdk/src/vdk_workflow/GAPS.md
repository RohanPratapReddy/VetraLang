# vdk_workflow: status against docs/platform/vdk/11

| Part of the document | Status |
| :--- | :--- |
| 1 workflow at a glance | done as a table |
| 2 create a project | subset: templates, file lists, name rule, option checks; writing files is the command's job (the new command is not built) |
| 3 to 7 edit, build, test, run, package loops | data only: watch debounce values; the commands are not built |
| 10 bootstrap workflow | done as a table of tasks and commands |
| 11 machine path | done as a table; the designed rows depend on pending conventions R6-VDK-06 and R6-VDK-20 |
| 12 cross and device workflow | open: depends on the targets module and sysroot policy |
| 13 to 15 editor, language server, debug adapter | subset: facility table; `vdk_lsp_command` answers `VDK_ERR_NOT_IMPLEMENTED` (no language server command is defined) |
| 16 terminal behaviour | subset: color resolution, debounce, interrupt rule, progress rule; no terminal probe exists (no `ioctl` intrinsic), so the caller passes the tty flag |
| 17 gaps W-1 to W-6 | done as a table |

Rigorous tests needed later: color resolution over the full cross product of flag, NO_COLOR, CLICOLOR_FORCE, VETRA_COLOR and tty, package name boundary matrix, template file lists against the committed samples.

Typed forms (Result/Option/closures) of part of this module: `vdk_typed/GAPS.md`.
