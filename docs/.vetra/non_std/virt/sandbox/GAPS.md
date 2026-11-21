# virt_sandbox: status of the document sections

Rigorous tests still to write: program shape against libseccomp output, jump offset table, argument filters, capability mask corpus, size limit boundary.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 structs | subset | instruction and capability mask; profile, Landlock records not built |
| 3 jail state machine | blocked | needs prctl, seccomp, unshare host calls |
| 4 compiler | subset | allow list program for x86_64 and aarch64; no argument rules, no per rule actions |
| 5 seccomp reference | subset | constants and program shape; load flags and notify blocked |
| 6 capabilities | subset | mask set, clear, test; capset blocked |
| 7 Landlock | blocked | needs kernel calls |
| 8 mount jails | blocked | needs mount and pivot_root |
| 9 other operating systems | blocked | not built |
| 12 errors | done | constants 10920 .. 10939 |
| typed part (level 8) | done | allow list compile over a number slice (`vsb_compile_list`, removes the no-arrays gap), `SandboxHost` trait with `NoSandboxHost`, `vsb_jail`, closure `vsb_caps_each`; prctl, seccomp load, Landlock still need the kernel |
