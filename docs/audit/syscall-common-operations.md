# System calls that do the same job across kernels

A comparison of the system call lists in `/root/projects/.docs/` (outside this repository), with one kernel neutral name for each job.

## Sources

| List | Kernel | Names read |
| :--- | :--- | ---: |
| `linux_syscalls.txt` | Linux, x86-64 table | 381 |
| `freebsd_syscalls.txt` | FreeBSD (compatibility and obsolete entries left out) | 417 |
| `netbsd_syscalls.txt` | NetBSD (compatibility and obsolete entries left out) | 335 |
| `openbsd_syscalls.txt` | OpenBSD (compatibility and obsolete entries left out) | 220 |
| `macos_bsd_syscalls.txt` | macOS, BSD calls | 455 |
| `macos_mach_traps.txt` | macOS, Mach traps | 62 |
| `nt_syscalls.txt` | Windows NT, native services (`Nt` names only) | 495 |
| `win32k_syscalls.txt` | Windows window and graphics services | 1548 |

## How to read the tables

* **74 jobs** are served on all six kernels (first group). In 49 of them every kernel has at least one direct call; in the other 25 at least one kernel
  serves the job only through a more general call. **26 further jobs** are shared by several kernels but missing on at least one (second group).
* ≈ marks a rough match: a general call that does the job through an argument or information class, or that differs clearly in behaviour.
* A cell lists the usual calls, not every variant. `none` means no call for the job was found in that kernel's list.
* Every call named in a table was checked by script to occur in the list of its kernel. **That the calls do the same job is judgment from general knowledge of
  these kernels**: the lists carry names and some signatures, not behaviour. Check the arguments and semantics before building on a row.
* macOS names are shown without the `sys_` prefix that some entries carry in the source list.
* Generic names are `snake_case`, say what is done, and use no kernel's own vocabulary.

## Corrections made when the toolkit was built

The `mvc` functions for the 74 jobs ([`../platform/vdk/25-mvc-system-operations.md`](../platform/vdk/25-mvc-system-operations.md)) compared signatures
for the calls they number. Changed here: `timed_sleep` on NetBSD also has `clock_nanosleep`; `memory_usage_advise` marks `posix_fadvise` of FreeBSD as
rough (advice about a file); `clock_read` on macOS no longer names `mach_timebase_info_trap` (from general knowledge it answers the ratio of the time
base and reads no clock). Rows that name a direct call still differ in arguments: process creation returns two values outside Linux, NetBSD pads file
positions, `kill` of macOS and semaphore control take other arguments.

## Jobs served on all six kernels

### Files and byte streams

| Generic name | Job | Linux | FreeBSD | NetBSD | OpenBSD | macOS | Windows NT |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `file_open` | open or create a file, get a handle | `open` `openat` `openat2` | `open` `openat` | `open` `openat` | `open` `openat` | `open` `openat` | `NtCreateFile` `NtOpenFile` |
| `handle_close` | release a handle | `close` `close_range` | `close` `close_range` | `close` | `close` `closefrom` | `close` | `NtClose` |
| `stream_read` | read bytes, also at an offset or into several buffers | `read` `pread` `readv` `preadv` | `read` `pread` `readv` `preadv` | `read` `pread` `readv` `preadv` | `read` `pread` `readv` `preadv` | `read` `pread` `readv` `preadv` | `NtReadFile` `NtReadFileScatter` |
| `stream_write` | write bytes, also at an offset or from several buffers | `write` `pwrite` `writev` `pwritev` | `write` `pwrite` `writev` `pwritev` | `write` `pwrite` `writev` `pwritev` | `write` `pwrite` `writev` `pwritev` | `write` `pwrite` `writev` `pwritev` | `NtWriteFile` `NtWriteFileGather` |
| `file_position_set` | move the read and write position | `lseek` | `lseek` | `lseek` | `lseek` | `lseek` | ≈ `NtSetInformationFile` |
| `file_information_query` | size, kind, times and other facts of a file | `stat` `fstat` `lstat` `newfstatat` `statx` | `fstat` `fstatat` | `stat` `fstat` `lstat` `fstatat` | `stat` `fstat` `lstat` `fstatat` | `stat` `fstat` `lstat` `fstatat` | `NtQueryInformationFile` `NtQueryAttributesFile` `NtQueryFullAttributesFile` |
| `file_times_set` | change access and modification times | `utimensat` `utimes` `utime` | `utimensat` `futimens` `utimes` | `utimensat` `futimens` `utimes` | `utimensat` `futimens` `utimes` | `utimes` `futimes` | ≈ `NtSetInformationFile` |
| `file_length_set` | cut or extend a file | `truncate` `ftruncate` | `truncate` `ftruncate` | `truncate` `ftruncate` | `truncate` `ftruncate` | `truncate` `ftruncate` | ≈ `NtSetInformationFile` |
| `file_remove` | remove a name of a file | `unlink` `unlinkat` | `unlink` `unlinkat` | `unlink` `unlinkat` | `unlink` `unlinkat` | `unlink` `unlinkat` | `NtDeleteFile` ≈ `NtSetInformationFile` |
| `file_rename` | rename or move | `rename` `renameat` `renameat2` | `rename` `renameat` | `rename` `renameat` | `rename` `renameat` | `rename` `renameat` `renameatx_np` | ≈ `NtSetInformationFile` |
| `file_hard_link_create` | give a file a further name | `link` `linkat` | `link` `linkat` | `link` `linkat` | `link` `linkat` | `link` `linkat` | ≈ `NtSetInformationFile` |
| `symbolic_link_create` | make a link that names a path | `symlink` `symlinkat` | `symlink` `symlinkat` | `symlink` `symlinkat` | `symlink` `symlinkat` | `symlink` `symlinkat` | ≈ `NtFsControlFile` |
| `symbolic_link_read` | read the path a link names | `readlink` `readlinkat` | `readlink` `readlinkat` | `readlink` `readlinkat` | `readlink` `readlinkat` | `readlink` `freadlink` | ≈ `NtFsControlFile` |
| `directory_create` | make a directory | `mkdir` `mkdirat` | `mkdir` `mkdirat` | `mkdir` `mkdirat` | `mkdir` `mkdirat` | `mkdir` `mkdirat` | ≈ `NtCreateFile` |
| `directory_remove` | remove an empty directory | `rmdir` `unlinkat` | `rmdir` `unlinkat` | `rmdir` `unlinkat` | `rmdir` `unlinkat` | `rmdir` `unlinkat` | ≈ `NtSetInformationFile` |
| `directory_entries_read` | list the names in a directory | `getdents` `getdents64` | `getdirentries` | `getdents` | `getdents` | `getdirentries` `getattrlistbulk` | `NtQueryDirectoryFile` `NtQueryDirectoryFileEx` |
| `file_data_flush` | force one file to storage | `fsync` `fdatasync` | `fsync` `fdatasync` | `fsync` `fdatasync` `fsync_range` | `fsync` | `fsync` `fdatasync` | `NtFlushBuffersFile` `NtFlushBuffersFileEx` |
| `storage_flush_all` | force all pending writes of a file system | `sync` `syncfs` | `sync` | `sync` | `sync` | `sync` | ≈ `NtFlushBuffersFile` |
| `file_lock_control` | lock and unlock a file or a range | `flock` `fcntl` | `flock` `fcntl` | `flock` `fcntl` | `flock` `fcntl` | `flock` `fcntl` | `NtLockFile` `NtUnlockFile` |
| `handle_property_control` | read and change properties of an open handle | `fcntl` | `fcntl` | `fcntl` | `fcntl` | `fcntl` | ≈ `NtQueryInformationFile` ≈ `NtSetInformationObject` |
| `device_request` | send a device or file system specific command | `ioctl` | `ioctl` | `ioctl` | `ioctl` | `ioctl` `fsctl` | `NtDeviceIoControlFile` `NtFsControlFile` |
| `handle_duplicate` | make a second handle to the same object | `dup` `dup2` `dup3` | `dup` `dup2` | `dup` `dup2` `dup3` | `dup` `dup2` `dup3` | `dup` `dup2` | `NtDuplicateObject` |
| `byte_pipe_create` | make a one way byte channel | `pipe` `pipe2` | `pipe2` | `pipe` `pipe2` | `pipe` `pipe2` | `pipe` | `NtCreateNamedPipeFile` |
| `volume_information_query` | space and facts of a mounted file system | `statfs` `fstatfs` | `statfs` `fstatfs` `getfsstat` | `statvfs1` `fstatvfs1` `getvfsstat` | `statfs` `fstatfs` `getfsstat` | `statfs` `fstatfs` `getfsstat` | `NtQueryVolumeInformationFile` |
| `storage_quota_control` | read and set storage quotas | `quotactl` `quotactl_fd` | `quotactl` | `__quotactl` | `quotactl` | `quotactl` | `NtQueryQuotaInformationFile` `NtSetQuotaInformationFile` |
| `file_change_watch` | be told when files or directories change | `inotify_add_watch` `fanotify_mark` | `kevent` | `kevent` | `kevent` | `kevent` | `NtNotifyChangeDirectoryFile` `NtNotifyChangeDirectoryFileEx` |
| `access_right_check` | ask whether an access would be allowed | `access` `faccessat` `faccessat2` | `access` `faccessat` `eaccess` | `access` `faccessat` | `access` `faccessat` | `access` `faccessat` | ≈ `NtAccessCheck` |
| `access_rule_change` | change permissions or owner | `chmod` `fchmod` `chown` `fchown` | `chmod` `fchmod` `chown` `fchown` | `chmod` `fchmod` `chown` `fchown` | `chmod` `fchmod` `chown` `fchown` | `chmod` `fchmod` `chown` `fchown` | `NtSetSecurityObject` |

### Memory

| Generic name | Job | Linux | FreeBSD | NetBSD | OpenBSD | macOS | Windows NT |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `memory_region_obtain` | get address space, anonymous or backed by a file | `mmap` `brk` | `mmap` | `mmap` | `mmap` | `mmap` `_kernelrpc_mach_vm_allocate_trap` `_kernelrpc_mach_vm_map_trap` | `NtAllocateVirtualMemory` `NtMapViewOfSection` |
| `memory_region_release` | give address space back | `munmap` | `munmap` | `munmap` | `munmap` | `munmap` `_kernelrpc_mach_vm_deallocate_trap` | `NtFreeVirtualMemory` `NtUnmapViewOfSection` |
| `memory_protection_set` | change read, write and execute rights | `mprotect` `pkey_mprotect` | `mprotect` | `mprotect` | `mprotect` | `mprotect` `_kernelrpc_mach_vm_protect_trap` | `NtProtectVirtualMemory` |
| `memory_pin` | keep pages resident | `mlock` `mlock2` `mlockall` | `mlock` `mlockall` | `mlock` `mlockall` | `mlock` `mlockall` | `mlock` `mlockall` | `NtLockVirtualMemory` |
| `memory_unpin` | allow pages to be paged out again | `munlock` `munlockall` | `munlock` `munlockall` | `munlock` `munlockall` | `munlock` `munlockall` | `munlock` `munlockall` | `NtUnlockVirtualMemory` |
| `mapped_memory_flush` | write changed mapped pages to their file | `msync` | `msync` | `msync` | `msync` | `msync` | `NtFlushVirtualMemory` |
| `memory_usage_advise` | tell the kernel how pages will be used | `madvise` | `madvise` ≈ `posix_fadvise` | `madvise` | `madvise` | `madvise` | ≈ `NtSetInformationVirtualMemory` |
| `shared_memory_create` | make memory that processes can share | `shmget` `memfd_create` | `shmget` `shm_open2` | `shmget` `memfd_create` | `shmget` | `shmget` `shm_open` | `NtCreateSection` `NtOpenSection` |
| `shared_memory_attach` | map shared memory into a process | `shmat` `mmap` | `shmat` `mmap` | `shmat` `mmap` | `shmat` `mmap` | `shmat` `mmap` | `NtMapViewOfSection` `NtMapViewOfSectionEx` |
| `shared_memory_detach` | unmap shared memory | `shmdt` `munmap` | `shmdt` `munmap` | `shmdt` `munmap` | `shmdt` `munmap` | `shmdt` `munmap` | `NtUnmapViewOfSection` `NtUnmapViewOfSectionEx` |
| `paging_space_add` | add storage for paged out memory | `swapon` `swapoff` | `swapon` `swapoff` | `swapctl` | `swapctl` | `swapon` `macx_swapon` `macx_swapoff` | `NtCreatePagingFile` |

### Processes

| Generic name | Job | Linux | FreeBSD | NetBSD | OpenBSD | macOS | Windows NT |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `process_create` | make a new process | `fork` `vfork` `clone` `clone3` | `fork` `vfork` `rfork` `pdfork` | `fork` `vfork` `__clone` | `fork` `vfork` | `fork` `vfork` `posix_spawn` | `NtCreateUserProcess` `NtCreateProcessEx` |
| `program_start` | start a program image | `execve` `execveat` | `execve` `fexecve` | `execve` `fexecve` | `execve` | `execve` `posix_spawn` | ≈ `NtCreateUserProcess` |
| `process_exit` | end the calling process | `exit_group` `exit` | `_exit` | `exit` | `exit` | `exit` | `NtTerminateProcess` |
| `process_terminate` | end or signal another process | `kill` `pidfd_send_signal` | `kill` `pdkill` | `kill` | `kill` | `kill` `terminate_with_payload` | `NtTerminateProcess` |
| `child_process_wait` | wait until a process ends and read its result | `wait4` `waitid` | `wait4` `wait6` `pdwait` | `wait4` `wait6` | `wait4` `waitid` | `wait4` `waitid` | ≈ `NtWaitForSingleObject` ≈ `NtQueryInformationProcess` |
| `process_information_query` | identifiers and state of a process | `getpid` `getppid` | `getpid` `getppid` | `getpid` `getppid` | `getpid` `getppid` | `getpid` `getppid` `proc_info` | `NtQueryInformationProcess` |
| `process_priority_set` | change scheduling priority | `setpriority` `getpriority` | `setpriority` `getpriority` | `setpriority` `getpriority` | `setpriority` `getpriority` | `setpriority` `getpriority` | ≈ `NtSetInformationProcess` |
| `process_limit_set` | bound the resources a process may use | `setrlimit` `getrlimit` `prlimit64` | `setrlimit` `getrlimit` | `setrlimit` `getrlimit` | `setrlimit` `getrlimit` | `setrlimit` `getrlimit` | ≈ `NtSetInformationProcess` ≈ `NtSetInformationJobObject` |
| `process_usage_query` | processor time and memory used | `getrusage` `times` | `getrusage` | `getrusage` | `getrusage` | `getrusage` | ≈ `NtQueryInformationProcess` |
| `process_group_control` | manage processes as a group | `setpgid` `setsid` `getpgid` | `setpgid` `setsid` `getpgid` | `setpgid` `setsid` `getpgid` | `setpgid` `setsid` `getpgid` | `setpgid` `setsid` `getpgid` | ≈ `NtCreateJobObject` ≈ `NtAssignProcessToJobObject` |
| `process_debug_control` | trace and inspect another process | `ptrace` `process_vm_readv` `process_vm_writev` | `ptrace` `pdptrace` | `ptrace` | `ptrace` | `ptrace` `task_read_for_pid` | `NtDebugActiveProcess` `NtReadVirtualMemory` `NtWriteVirtualMemory` |

### Threads and synchronization

| Generic name | Job | Linux | FreeBSD | NetBSD | OpenBSD | macOS | Windows NT |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `thread_create` | start a thread | `clone` `clone3` | `thr_new` `thr_create` | `_lwp_create` | `__tfork` | `bsdthread_create` | `NtCreateThreadEx` `NtCreateThread` |
| `thread_exit` | end the calling thread | `exit` | `thr_exit` | `_lwp_exit` | `__threxit` | `bsdthread_terminate` | `NtTerminateThread` |
| `thread_identity_query` | identify the calling thread | `gettid` | `thr_self` | `_lwp_self` | `getthrid` | `thread_selfid` `thread_self_trap` | ≈ `NtQueryInformationThread` |
| `thread_interrupt` | signal or wake one particular thread | `tgkill` `tkill` | `thr_kill` `thr_kill2` | `_lwp_kill` | `thrkill` | `__pthread_kill` | ≈ `NtAlertThread` ≈ `NtQueueApcThread` |
| `thread_yield` | give up the processor | `sched_yield` | `sched_yield` `yield` | `sched_yield` | `sched_yield` | `swtch` `swtch_pri` `thread_switch` | `NtYieldExecution` |
| `thread_name_set` | name a thread | `prctl` | `thr_set_name` | `_lwp_setname` | `setthrname` | ≈ `proc_info` | ≈ `NtSetInformationThread` |
| `wait_on_address` | sleep until a memory word or token is signalled | `futex` `futex_wait` `futex_waitv` | `_umtx_op` | `__futex` `_lwp_park` | `futex` `__thrsleep` | `ulock_wait` `ulock_wait2` `psynch_mutexwait` | `NtWaitForAlertByThreadId` `NtWaitForKeyedEvent` |
| `wake_on_address` | wake those sleeping on it | `futex` `futex_wake` | `_umtx_op` `thr_wake` | `__futex` `_lwp_unpark` | `futex` `__thrwakeup` | `ulock_wake` `psynch_mutexdrop` | `NtAlertThreadByThreadId` `NtReleaseKeyedEvent` |
| `counting_semaphore_control` | create and operate a counting semaphore | `semget` `semop` `semctl` | `semget` `semop` `ksem_open` `ksem_wait` | `semget` `semop` `_ksem_open` `_ksem_wait` | `semget` `semop` `__semctl` | `semget` `semop` `sem_open` `semaphore_wait_trap` | `NtCreateSemaphore` `NtReleaseSemaphore` |
| `message_queue_transfer` | send and receive whole messages between processes | `msgsnd` `msgrcv` `mq_timedsend` `mq_timedreceive` | `msgsnd` `msgrcv` `kmq_timedsend` `kmq_timedreceive` | `msgsnd` `msgrcv` `mq_send` `mq_receive` | `msgsnd` `msgrcv` | `msgsnd` `msgrcv` `mach_msg2_trap` | ≈ `NtAlpcSendWaitReceivePort` |
| `execution_context_resume` | return from an interrupted context | `rt_sigreturn` | `sigreturn` `setcontext` | `setcontext` | `sigreturn` | `sigreturn` | `NtContinue` `NtContinueEx` |

### Events and time

| Generic name | Job | Linux | FreeBSD | NetBSD | OpenBSD | macOS | Windows NT |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `readiness_wait_many` | wait until one of many objects is ready | `poll` `ppoll` `select` `epoll_wait` | `poll` `ppoll` `select` `kevent` | `poll` `pollts` `select` `kevent` | `poll` `ppoll` `select` `kevent` | `poll` `select` `kevent` `kevent_qos` | `NtWaitForMultipleObjects` `NtRemoveIoCompletionEx` |
| `event_queue_create` | make a queue that collects events | `epoll_create` `epoll_create1` | `kqueue` | `kqueue` `kqueue1` | `kqueue` `kqueue1` | `kqueue` | `NtCreateIoCompletion` |
| `event_queue_change` | add or remove sources of such a queue | `epoll_ctl` | `kevent` | `kevent` | `kevent` | `kevent` | ≈ `NtAssociateWaitCompletionPacket` ≈ `NtSetInformationFile` |
| `clock_read` | read a clock | `clock_gettime` `gettimeofday` `time` | `clock_gettime` `gettimeofday` | `clock_gettime` `gettimeofday` | `clock_gettime` `gettimeofday` | `gettimeofday` | `NtQuerySystemTime` `NtQueryPerformanceCounter` |
| `clock_set` | set the system clock | `clock_settime` `settimeofday` | `clock_settime` `settimeofday` | `clock_settime` `settimeofday` | `clock_settime` `settimeofday` | `settimeofday` | `NtSetSystemTime` |
| `timed_sleep` | sleep for or until a time | `nanosleep` `clock_nanosleep` | `nanosleep` `clock_nanosleep` | `nanosleep` `clock_nanosleep` | `nanosleep` | `clock_sleep_trap` `mach_wait_until_trap` | `NtDelayExecution` |
| `timer_control` | create and arm a timer | `timer_create` `timer_settime` `timerfd_create` `setitimer` | `ktimer_create` `ktimer_settime` `setitimer` | `timer_create` `timer_settime` `setitimer` | `setitimer` | `setitimer` `mk_timer_create_trap` `mk_timer_arm_trap` | `NtCreateTimer` `NtSetTimer` `NtCreateTimer2` |

### Identity and system

| Generic name | Job | Linux | FreeBSD | NetBSD | OpenBSD | macOS | Windows NT |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `credential_query` | read the identity and rights of a process | `getuid` `geteuid` `getgid` `getgroups` | `getuid` `geteuid` `getgid` `getgroups` | `getuid` `geteuid` `getgid` `getgroups` | `getuid` `geteuid` `getgid` `getgroups` | `getuid` `geteuid` `getgid` `getgroups` | `NtOpenProcessToken` `NtQueryInformationToken` |
| `credential_change` | change or narrow that identity | `setuid` `setgid` `setgroups` `setresuid` | `setuid` `setgid` `setgroups` `setresuid` | `setuid` `setgid` `setgroups` | `setuid` `setgid` `setgroups` `setresuid` | `setuid` `setgid` `setgroups` | `NtAdjustPrivilegesToken` `NtSetInformationToken` `NtImpersonateThread` |
| `system_information_query` | read kernel and machine information | `uname` `sysinfo` | `__sysctl` `__sysctlbyname` | `__sysctl` | `sysctl` | `sysctl` `sysctlbyname` | `NtQuerySystemInformation` |
| `system_setting_change` | change a kernel or machine setting | `sethostname` `setdomainname` | `__sysctl` `__sysctlbyname` | `__sysctl` | `sysctl` | `sysctl` `sysctlbyname` | `NtSetSystemInformation` |
| `machine_restart` | restart or power off | `reboot` | `reboot` | `reboot` | `reboot` | `reboot` | `NtShutdownSystem` |
| `kernel_event_trace` | record events for tracing | `perf_event_open` `bpf` | `ktrace` `utrace` | `ktrace` `utrace` | `ktrace` `utrace` | `kdebug_trace` `kdebug_trace64` | ≈ `NtTraceControl` ≈ `NtTraceEvent` |

## Jobs shared by several kernels only

### Networking (Windows NT has no socket calls in these lists)

| Generic name | Job | Linux | FreeBSD | NetBSD | OpenBSD | macOS | Windows NT |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `socket_create` | make a communication endpoint | `socket` `socketpair` | `socket` `socketpair` | `socket` `socketpair` | `socket` `socketpair` | `socket` `socketpair` | none |
| `socket_address_bind` | give a socket its address | `bind` | `bind` `bindat` | `bind` | `bind` | `bind` | none |
| `socket_listen` | accept incoming connections | `listen` | `listen` | `listen` | `listen` | `listen` | none |
| `socket_accept` | take one connection | `accept` `accept4` | `accept` `accept4` | `accept` `paccept` | `accept` `accept4` | `accept` | none |
| `socket_connect` | connect to a peer | `connect` | `connect` `connectat` | `connect` | `connect` | `connect` `connectx` | none |
| `socket_send` | send data or messages | `sendto` `sendmsg` `sendmmsg` | `sendto` `sendmsg` | `sendto` `sendmsg` `sendmmsg` | `sendto` `sendmsg` `sendmmsg` | `sendto` `sendmsg` `sendmsg_x` | none |
| `socket_receive` | receive data or messages | `recvfrom` `recvmsg` `recvmmsg` | `recvfrom` `recvmsg` | `recvfrom` `recvmsg` `recvmmsg` | `recvfrom` `recvmsg` `recvmmsg` | `recvfrom` `recvmsg` `recvmsg_x` | none |
| `socket_option_control` | read and set socket options | `setsockopt` `getsockopt` | `setsockopt` `getsockopt` | `setsockopt` `getsockopt` | `setsockopt` `getsockopt` | `setsockopt` `getsockopt` | none |
| `socket_address_query` | read own and peer address | `getsockname` `getpeername` | `getsockname` `getpeername` | `getsockname` `getpeername` | `getsockname` `getpeername` | `getsockname` `getpeername` | none |
| `socket_shutdown` | close one or both directions | `shutdown` | `shutdown` | `shutdown` | `shutdown` | `shutdown` | none |

### Common to several kernels, missing on at least one

| Generic name | Job | Linux | FreeBSD | NetBSD | OpenBSD | macOS | Windows NT |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `signal_handler_set` | choose what happens on a signal | `rt_sigaction` | `sigaction` | `__sigaction_sigtramp` | `sigaction` | `sigaction` | none |
| `signal_mask_set` | block and unblock signals | `rt_sigprocmask` | `sigprocmask` | `sigprocmask` | `sigprocmask` | `sigprocmask` | none |
| `working_directory_change` | change the current directory | `chdir` `fchdir` | `chdir` `fchdir` | `chdir` `fchdir` | `chdir` `fchdir` | `chdir` `fchdir` | none |
| `file_system_attach` | mount a file system | `mount` `fsmount` `move_mount` | `mount` `nmount` | `mount` | `mount` | `mount` `fmount` | none |
| `file_system_detach` | unmount a file system | `umount2` | `unmount` | `unmount` | `unmount` | `unmount` | none |
| `random_bytes_obtain` | get secure random bytes | `getrandom` | `getrandom` | `getrandom` | `getentropy` | `getentropy` | none |
| `extended_attribute_control` | named attributes on files | `getxattr` `setxattr` `listxattr` | `extattr_get_file` `extattr_set_file` | `getxattr` `setxattr` `extattr_get_file` | none | `getxattr` `setxattr` `listxattr` | ≈ `NtQueryEaFile` ≈ `NtSetEaFile` |
| `asynchronous_transfer_submit` | start reads and writes that finish later | `io_submit` `io_uring_enter` | `aio_read` `aio_write` `lio_listio` | `aio_read` `aio_write` `lio_listio` | none | `aio_read` `aio_write` `lio_listio` | `NtSubmitIoRing` `NtReadFile` |
| `memory_residency_query` | ask which pages are resident | `mincore` | `mincore` | `mincore` | none | `mincore` | ≈ `NtQueryVirtualMemory` |
| `thread_processor_set` | choose the processors of a thread | `sched_setaffinity` | `cpuset_setaffinity` | `_sched_setaffinity` | none | none | ≈ `NtSetInformationThread` |
| `thread_pause_resume` | stop and continue a thread | none | `thr_suspend` `thr_wake` | `_lwp_suspend` `_lwp_continue` | none | none | `NtSuspendThread` `NtResumeThread` |
| `process_reference_open` | get a handle for a process | `pidfd_open` | `pdopenpid` | none | none | `task_for_pid` | `NtOpenProcess` |
| `process_confinement` | give up rights for good | `seccomp` `landlock_restrict_self` | `cap_enter` `cap_rights_limit` | none | `pledge` `unveil` | ≈ `__mac_syscall` | ≈ `NtFilterToken` ≈ `NtCreateLowBoxToken` |
| `kernel_extension_load` | load and unload kernel modules | `init_module` `finit_module` `delete_module` | `kldload` `kldunload` | `modctl` | none | none | `NtLoadDriver` `NtUnloadDriver` |
| `clock_slew` | adjust the clock gradually | `adjtimex` `clock_adjtime` | `adjtime` `ntp_adjtime` | `adjtime` `ntp_adjtime` | `adjtime` `adjfreq` | `adjtime` `ntp_adjtime` | none |
| `memory_order_barrier_all` | force memory ordering on all threads | `membarrier` | `membarrier` | none | none | none | `NtFlushProcessWriteBuffers` |

## Differences that matter for a common layer

* **Windows NT works on handles and information classes.** One call such as `NtSetInformationFile` covers rename, link, resize, delete and position, so a
  generic name above can map to a call plus a class value.
* **Windows NT process creation does not split** into copying the process and then replacing the program; `program_start` there creates a new process.
* **Windows NT has no signals** and no socket calls in these lists. As general knowledge, not from the lists: sockets are reached through device requests to a
  driver, and faults arrive as exceptions.
* **Names are not stable on every kernel.** Windows service numbers change between builds, and the supported interface on Windows, macOS and OpenBSD is the
  system library, not the raw call.
* **The window and graphics list** (`win32k_syscalls.txt`) has no counterpart in the other kernels' lists, where those jobs belong to user programs and
  device requests. None of its calls is matched above.

## Not covered

Calls peculiar to one kernel (for example the Windows registry, transactions and enclaves, Linux keys and namespaces, FreeBSD jails, the macOS Mach port
calls beyond messages) are not listed.
