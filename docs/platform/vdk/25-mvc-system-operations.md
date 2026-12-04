# `mvc` system operations (`vetra/vdk/vre/vlib/mvc/operations/`)

One function for each of the 74 jobs that the "all six kernels" tables of [`../../audit/syscall-common-operations.md`](../../audit/syscall-common-operations.md)
name, for people who write a kernel, an operating system or its programs with `mvc`. Helpers only, under the scope rule of
[`24-mvc-development-toolkit.md`](24-mvc-development-toolkit.md): no program, no loop, no hidden state, caller buffers, explicit results, no allocation.

## Names

The function for a job is the neutral name with `operation_` in front (`operation_file_open`). `mvc` has one flat name space for modules and functions and
its user library already has `handle_close`, `file_remove`, `thread_yield` and `clock_read`, so the bare names cannot be used.

## Modules

| Module | Holds | Profiles |
| :--- | :--- | :--- |
| `operation_table` | job and call identifiers, the table `Operations`, replacing and renumbering | all |
| `operation_records` | records the Linux calls fill or read | all |
| `linux_numbers` | Linux numbers: x86-64, and the generic table of AArch64 and RISC-V 64 | all |
| `other_numbers` | numbers of FreeBSD, NetBSD, OpenBSD and macOS, **never run** | all |
| `file_operations`, `memory_operations`, `process_operations`, `thread_operations`, `event_operations`, `identity_operations` | the 74 operations | all |
| `linux_trap` | the trap of a Linux user program and `linux_operations_start` | user |
| `linux_threads` | thread starting for `thread_create` through the user library | user, x86-64 |

`vpi` is the facade of everything but the last two. Only `linux_trap` and `linux_threads` reach a kernel. The operations themselves contain no system call,
so they build in the kernel and firmware profiles, where the program supplies the trap (a dispatcher of its own, an imitation, a forwarder). The refusals of
the `mvc` user profile are unchanged.

## Results

`int64`: zero or more is the answer of the kernel; -1 to -4095 is a negated error number; `OPERATION_NOT_SUPPORTED` (-4096): no number and no replacement;
`OPERATION_BAD_ARGUMENT` (-4097): refused by the operation before anything was asked. `operation_failed` and `operation_error_number` read them.
The kernels with a carry flag convention (the BSD kernels, macOS) need a trap of the program that turns their error into the negative number.

## Using, changing and replacing

```
$var: Operations table;
linux_operations_start(&mut table);                    # trap and numbers of the machine built for
operation_file_open(&table, operation_current_directory(&table), "name" as ptr, 0, 0);
```

All of this is done from the program, without editing a shipped file.

| To change | Use |
| :--- | :--- |
| the number of one call | `operations_number_set(&mut table, CALL_..., number)`; `OPERATION_NO_NUMBER` takes it away |
| a whole number table | `linux_numbers_x86_64`, `linux_numbers_generic`, `freebsd_numbers`, ... or assignments to `table.number` |
| the way into the kernel | `operations_start(&mut table, trap, context)`; the trap sees job, call, number and six arguments |
| one job | `operations_replace(&mut table, JOB_..., handler, context)`, `operations_restore` |
| a job, then go on with the default | a handler that edits the request and calls `operations_pass` |
| values that differ between kernels | `table.current_directory`, `table.remove_directory_flag`, `table.event_record_bytes` |

New numbers leave replaced jobs replaced. A replaced job also receives what the default would refuse. The argument layout of every operation is the body of
its function: a `SystemCall` with the arguments in the order of the Linux call. Example with every one of these:
`tests/vdk/vre/vlib/mvc/system_operations_imitation.vtra`.

## What is supported where

Columns: **x86-64** is Linux on x86-64 with `linux_operations_start`: `run` means a test made the real call on the build host (Linux 7.0); `imitation` means
the number and argument layout were checked over an imitation trap only, because the call restarts, sets or traces something. **generic** is Linux on AArch64
and RISC-V 64: **compiled only**, nothing was run. The last four columns are **never run**: `yes`, `part` (see the note), `-` (answers not supported until the
program numbers or replaces it). Windows NT has no table: its service numbers change between builds, so every job is `-` until replaced.

| Job (`operation_` + name) | x86-64 | generic | FreeBSD | NetBSD | OpenBSD | macOS | Note |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Files and byte streams** | | | | | | | |
| `file_open` | run | compiled | yes | yes | yes | yes | |
| `handle_close` | run | compiled | yes | yes | yes | yes | |
| `stream_read` | run | compiled | yes | part | yes | yes | also `_pieces`; NetBSD: not at an offset |
| `stream_write` | run | compiled | yes | part | yes | yes | also `_pieces`; NetBSD: not at an offset |
| `file_position_set` | run | compiled | yes | - | yes | yes | |
| `file_information_query` | run | compiled | - | - | - | - | `statx` |
| `file_times_set` | run | compiled | yes | yes | yes | - | |
| `file_length_set` | run | compiled | yes | - | yes | yes | by handle |
| `file_remove` | run | compiled | yes | yes | yes | yes | |
| `file_rename` | run | compiled | part | part | part | part | others: flags 0 only |
| `file_hard_link_create` | run | compiled | yes | yes | yes | yes | |
| `symbolic_link_create` | run | compiled | yes | yes | yes | yes | |
| `symbolic_link_read` | run | compiled | yes | yes | yes | yes | |
| `directory_create` | run | compiled | yes | yes | yes | yes | |
| `directory_remove` | run | compiled | yes | yes | yes | yes | |
| `directory_entries_read` | run | compiled | yes | yes | yes | - | records are the kernel's |
| `file_data_flush` | run | compiled | yes | yes | part | yes | OpenBSD: no data only form |
| `storage_flush_all` | run | compiled | part | part | part | part | others: every file system only; the test asked one |
| `file_lock_control` | run | compiled | yes | yes | yes | yes | |
| `handle_property_control` | run | compiled | yes | yes | yes | yes | |
| `device_request` | run | compiled | yes | yes | yes | yes | |
| `handle_duplicate` | run | compiled | part | yes | yes | part | FreeBSD, macOS: no flags |
| `byte_pipe_create` | run | compiled | yes | yes | yes | - | |
| `volume_information_query` | run | compiled | - | - | - | - | |
| `storage_quota_control` | imitation | compiled | - | - | - | - | |
| `file_change_watch` | run | compiled | - | - | - | - | `inotify` |
| `access_right_check` | run | compiled | yes | yes | yes | yes | |
| `access_rule_change` | run | compiled | yes | yes | yes | yes | |
| **Memory** | | | | | | | |
| `memory_region_obtain` | run | compiled | yes | - | yes | yes | |
| `memory_region_release` | run | compiled | yes | yes | yes | yes | |
| `memory_protection_set` | run | compiled | yes | yes | yes | yes | |
| `memory_pin` | run | compiled | part | part | part | part | others: no flags for a range |
| `memory_unpin` | run | compiled | yes | yes | yes | part | macOS: ranges only |
| `mapped_memory_flush` | run | compiled | yes | yes | yes | yes | |
| `memory_usage_advise` | run | compiled | yes | yes | yes | yes | |
| `shared_memory_create` | run | compiled | yes | yes | yes | yes | System V; also `operation_shared_memory_remove` |
| `shared_memory_attach` | run | compiled | yes | yes | yes | yes | |
| `shared_memory_detach` | run | compiled | yes | yes | yes | yes | |
| `paging_space_add` | imitation | compiled | - | - | - | - | also stops use |
| **Processes** | | | | | | | |
| `process_create` | run | compiled | - | - | - | - | others return two values |
| `program_start` | run | compiled | yes | yes | yes | yes | |
| `process_exit` | run | compiled | yes | yes | yes | yes | |
| `process_terminate` | run | compiled | yes | yes | yes | - | run on own children |
| `child_process_wait` | run | compiled | yes | yes | yes | yes | |
| `process_information_query` | run | compiled | yes | yes | yes | yes | own and parent number |
| `process_priority_set` | run | compiled | part | part | part | part | others: change only |
| `process_limit_set` | run | compiled | - | - | - | - | `prlimit64` |
| `process_usage_query` | run | compiled | yes | yes | yes | yes | |
| `process_group_control` | run | compiled | yes | yes | yes | yes | |
| `process_debug_control` | imitation | compiled | yes | yes | yes | yes | requests are the kernel's |
| **Threads and synchronization** | | | | | | | |
| `thread_create` | run | - | - | - | - | - | x86-64: after `linux_threads_install`; elsewhere replace it |
| `thread_exit` | run | compiled | - | - | - | - | |
| `thread_identity_query` | run | compiled | - | yes | yes | yes | |
| `thread_interrupt` | run | compiled | - | - | - | - | run on an own child |
| `thread_yield` | run | compiled | yes | yes | yes | - | |
| `thread_name_set` | run | compiled | - | - | - | - | |
| `wait_on_address` | run | compiled | - | - | - | - | `futex` |
| `wake_on_address` | run | compiled | - | - | - | - | `futex` |
| `counting_semaphore_control` | run | compiled | part | part | part | part | others: make and change only; removing needs a replacement |
| `message_queue_transfer` | run | compiled | yes | yes | yes | yes | System V |
| `execution_context_resume` | - | - | - | - | - | - | no safe default: belongs to the signal or interrupt frame of the program |
| **Events and time** | | | | | | | |
| `readiness_wait_many` | run | compiled | part | part | part | - | also `operation_event_queue_wait`, Linux only |
| `event_queue_create` | run | compiled | - | - | - | - | `epoll` |
| `event_queue_change` | run | compiled | - | - | - | - | `epoll` |
| `clock_read` | run | compiled | yes | yes | yes | - | |
| `clock_set` | imitation | compiled | yes | yes | yes | - | |
| `timed_sleep` | run | compiled | - | - | - | - | |
| `timer_control` | run | compiled | - | - | - | - | `timerfd` |
| **Identity and system** | | | | | | | |
| `credential_query` | run | compiled | yes | yes | yes | yes | |
| `credential_change` | imitation | compiled | yes | part | yes | part | NetBSD, macOS: no "all identities" forms |
| `system_information_query` | run | compiled | - | - | - | - | |
| `system_setting_change` | imitation | compiled | - | - | - | - | host and domain name |
| `machine_restart` | imitation | compiled | - | - | - | - | restart, halt, power off |
| `kernel_event_trace` | imitation | compiled | - | - | - | - | |

On x86-64: 65 jobs run, 8 checked over the imitation only, 1 not supported by default (`thread_create` counted as run, with `linux_threads` installed).

## Other kernels

Numbers were taken from the lists of [`../../audit/syscall-common-operations.md`](../../audit/syscall-common-operations.md) (outside the repository) and
compared with them by script. A call has a number only where the listed signature takes the arguments the operation lays out. Flags, commands, requests, clock
identifiers and records are the kernel's own: the constants and records shipped here are those of Linux. From general knowledge, not from the lists: the working
folder handle and the folder removal flag of these kernels; that macOS and OpenBSD support their system library and not the raw call; that a macOS trap on
x86-64 adds the class `0x2000000`; that the timed sleep of FreeBSD and NetBSD answers an error as a positive result (it is left without a number).

## Tests

| Test (`tests/vdk/vre/vlib/mvc/`) | What |
| :--- | :--- |
| `system_operations_imitation.vtra` | every job over a noting trap: numbers, arguments, refusals, changing and replacing, other tables. Imports no trap |
| `system_operations_files.vtra` | real calls on files and pipes of its own |
| `system_operations_running.vtra` | real calls: memory, own children and threads, private System V objects (removed), events, clocks read, information |
| `parts/guarded_operations.vtra` | the table of the two real tests: restart, clock setting, paging space, settings, identity changes, quotas and tracing are replaced and unnumbered, and are not called |
| `every_module_builds.vtra` | the facade builds in every profile; the Linux modules only where meant |
