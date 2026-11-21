# Fs module: status of every section of std-fs-library.md

Status words: `done` (the section is implemented and tested), `subset` (part built, the rest named), `blocked-by-rung` (needs a language feature the bootstrap compiler lacks), `blocked-by-intrinsic` (needs a system call the six intrinsics do not offer; the portable layer is built, a documented stub stands in, see `tests/tools/compiler_requests.table`), `blocked-by-hardware` (needs a device, no host oracle), `informative`. Rungs: `2a` payload enums, `3a` generics and traits, `4a` export lists, `5` classes, `7` state machines, `8` async and threads.

| Section id | Topic | Status | Notes |
| :--- | :--- | :--- | :--- |
| std-fs-library#file-system-direct-nvme-standard | title | informative | |
| std-fs-library#table-of-contents, #1, #12.5 | contents, architecture, migration | informative | |
| std-fs-library#1.1 | backend model | done | `FsBackend` with capability bits; the native backend and the scripted backend of the tests are two implementations |
| std-fs-library#1.2 | execution classes | blocked-by-rung | ASYNC and `$handle` need rung 8; every call is synchronous |
| std-fs-library#2 | direct NVMe I/O | blocked-by-hardware | `NvmeDirectController`, `NvmeIoOptions`, `NvmeNamespaceInfo`, `NvmeStatusType`, `NvmeSubmissionQueueEntry`, `NvmeCompletionQueueEntry` need PCI access and SPDK style mappings; nothing is simulated |
| std-fs-library#3 | file API | subset | see 3.1 to 3.4 |
| std-fs-library#3.1 | FileMetadata, File | subset | `FileMetadata` is `FsStat`, `File` is `IoFile`, `OpenFlag` and `OpenOptions` are `OpenOptions` plus `File_mode_flags`; `File_open`, `File_open_with`, `File_create`, `File_create_new`, `read`, `write`, `close`; `sync_all` is blocked-by-intrinsic (`fsync`); the timestamps, uid, gid, inode, device fields are filled only by a backend with stat (`fs_stat_decode`) |
| std-fs-library#3.2 | extended File signatures | subset | `SeekFrom` is `SeekWhence`, `read_exact`, `write_all`, seek, `stream_len`, truncation to zero; `read_at`, `write_at`, `set_len`, `sync_data`, `Advice` hints are blocked-by-intrinsic (`pread`, `pwrite`, `ftruncate`, `fdatasync`, `posix_fadvise`) |
| std-fs-library#3.3 | advisory locking | blocked-by-intrinsic | `LockMode`, `LockGuard`, `FileLock` need `fcntl`; `fs_lock` is the stub |
| std-fs-library#3.4 | whole file helpers | done | `read_bytes` is `fs_read_bytes`, `read_string` is `fs_read_string`, `write_bytes` is `fs_write_bytes`, `write_string` is `fs_write_string`, `append_bytes` is `fs_append_bytes`; `read_lines` needs lists (iterate with `BufReader_next_line`) |
| std-fs-library#4 | metadata, permissions, timestamps, xattrs | subset | `FileType` and `Permissions` (mode string, allows, readonly, from_mode) done and checked against `stat -c %A`; `metadata` is `fs_metadata` (probe on the native backend), `symlink_metadata`, `access`, `same_file`, `fs_info`, `FsInfo`, `mounts`, `MountEntry`, `is_mount`, `set_permissions`, `set_owner`, `set_times`, `FileTimes`, `Access`, `XattrFlag`, `Xattrs`: the syscall based ones are blocked-by-intrinsic (stubs `fs_set_permissions`, `fs_set_times`, `fs_set_owner`, `fs_space`); `mounts` and `is_mount` could read `/proc/self/mountinfo` and are not built |
| std-fs-library#5 | paths | subset | see 5.1 and 5.2 |
| std-fs-library#5.1 | PathBuf, Path, components | done | `PathBuf`, `Path`, `PurePath` are `str` plus the `Path_*` functions: components, parent, file_name, stem, extension, suffixes, with_name, with_stem, with_suffix, with_extension, join, is_absolute, has_root, starts_with, ends_with, is_relative_to, strip_prefix, lexically_normal, lexically_relative, lexically_proximate, as_posix, is_reserved_name, as_uri, from_uri, validate, extended_length, glob matching; process queries (`cwd`, `home`, `temp_dir`, `exe_path`, `current_dir`, `set_current_dir`) need `readlink` or `chdir` (`fs_temp_dir` and `fs_getenv` cover `temp_dir` through `/proc/self/environ`); `canonicalize`, `resolve`, `read_link`, `symlink`, `hard_link`, `touch`, `chmod`, `owner` are blocked-by-intrinsic (stubs); `absolute` needs the current directory; `PathBuf::push` and `pop` are `Path_join` and `Path_parent`; `match_glob` is `fs_glob_match` |
| std-fs-library#5.2 | platform rules | done | all eight rows (separator, absolute, case, lengths, normalisation, reserved names, symlinks informative, tilde and NUL) |
| std-fs-library#6 | directories, walking, globbing | subset | `create_dir`, `create_dir_all`, `remove_dir`, `remove_dir_all`, `remove_file` (`fs_` names), `read_dir` and `read_dir_sorted` (entry records), `Walker`, `WalkOptions`, `WalkEntry` as `fs_walk` with flags, `GlobMatcher`, `GlobOptions` as `fs_fnmatch` and `fs_glob_match`; the native backend lacks `getdents64`, `mkdir`, `rmdir`, `unlink`, so these operations answer `IO_E_NOSYS` there and are tested against a scripted backend; `DirIterator`, `DirEntry`, `DiskUsage` are lists and `statvfs` (blocked) |
| std-fs-library#7 | copy, move, links, remove, space | subset | `fs_copy_file` (data copy through read and write loops); `CopyOptions`, `ReflinkMode`, `ShutilOps` (`copy2`, `copytree`, `rmtree` is `fs_remove_dir_all`, `move`, `disk_usage`, `which`), `rename` (`fs_rename`), `rename_noreplace`, `rename_exchange`, `hard_link`, `symlink`, `read_link`, `canonicalize`, `space`, `current_dir`, `set_current_dir`: the syscall based ones are blocked-by-intrinsic |
| std-fs-library#8 | atomic operations, journals | subset | `atomic_write` is `fs_atomic_write` (temp file `O_EXCL|O_NOFOLLOW` mode 0600, write, rename, cleanup), `atomic_swap` is `fs_atomic_swap`, `AtomicWriteOptions`; `sync_dir` and the fsync steps are blocked-by-intrinsic; `atomic_write_with` needs closures (rung 6); `WriteJournal`, `JournalRecord` need truncation of a torn tail (`ftruncate`) and are not built |
| std-fs-library#8.1 | durability matrix | informative | |
| std-fs-library#9 | temporary files and directories | subset | `mkstemp` is `fs_mkstemp`, `mkdtemp` is `fs_mkdtemp`, `gettempdir` is `fs_temp_dir`, delete on close is `fs_temp_close`, names are 8 characters of a to z and 2 to 7 from `/dev/urandom` (`fs_temp_name`; `fs_temp_name_from` is the seeded form); `NamedTemporaryFile`, `TempDir`, `SpooledTemporaryFile` need `$drop` and allocation; `anonymous_tempfile` is `CFile_tmpfile` of the io module |
| std-fs-library#10 | file system watching | blocked-by-intrinsic | `FsWatcher`, `FsEvent`, `FsEventKind`, `WatchId`, `WatchOptions` need `inotify_init1` and friends |
| std-fs-library#11 | state machines, exports, examples | blocked-by-rung | `$stmac` (rung 7): `atomic_write_fsm`, `nvme_direct_io_fsm`, `nvme_direct_dma_pipeline` and the `$state_aw_temp_created`, `$state_aw_data_written`, `$state_aw_file_synced`, `$state_aw_renamed`, `$state_aw_committed`, `$state_aw_aborted`, `$state_nvme_idle`, `$state_nvme_sq_submitted`, `$state_nvme_dma_transfer`, `$state_nvme_cq_polled`, `$state_nvme_completed`, `$state_nvme_retry`, `$state_nvme_error` structs |
| std-fs-library#11.1, #11.2, #11.3 | lifecycle models | blocked-by-rung | as above |
| std-fs-library#11.4 | export declarations | blocked-by-rung | rung 4a; the facade says `$export: $all;` |
| std-fs-library#11.5 | worked examples | blocked-by-intrinsic | the examples walk directories with `getdents` |
| std-fs-library#12 | extended reference | informative | |
| std-fs-library#12.1 | open modes | done | the mode strings `r w a x + b` and their `OpenOptions`, checked by `diff_files` (bad mode strings, create_new, append) |
| std-fs-library#12.2 | FsErrorKind, FsError | done | the 20 codes, names, legacy ordinals and the errno mapping, checked against the UAPI headers |
| std-fs-library#12.3 | edge cases | subset | rename semantics, `PathBuf.join` absolute segment, NUL in paths, long Windows paths done; symlink loops, unlinking open files, case collisions need the missing calls |
| std-fs-library#12.4 | thread safety, parity | informative | |
| std-fs-library#12.6 | test guidance | subset | contract, unit, scripted backend, differential layer against host tools, oracle tables (`realpath`, `dirname`, `basename`, bash patterns, `stat`) |

Doc example census: 20 blocks, 16 gated, 2 module, 2 decl-only (`tests/stdlib/fs/doc_census.census`).

## Utilities (parts `stat`, `cmp`, `input`, `lines`, `utility_errors`; sections 13 to 22 of std-fs-library.md)

| Item | Status |
| :--- | :--- |
| stat constants, predicates, filemode | done |
| filecmp pure logic (ignores, membership, shallow decision, memo) | done |
| filecmp cmp/cmpfiles/dircmp over real files, report text | blocked: file access and `$list`/`$map` |
| fileinput state and counters | subset: no file reads, caller feeds lines; open hooks and inplace need closures and fs |
| linecache splitter and bookkeeping | subset: file loading, lazy loaders stubbed |

Rigorous tests needed later: every constant value, filemode matrix, dircmp report text, fileinput over real files, linecache invalidation.
