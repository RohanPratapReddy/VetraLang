d837494c 2026-12-02 compl_stable = fixpoint build (lang 171/171, ssa 167, python layers green, fuzz 500/0): fast instruction buffers, no crash on global initializers, --target/-O/--check/--help, closure environment, string tables
43e2ecea 2026-12-02 compl_stable = fixpoint build (lang 173/173, ssa 173, tree 90, python layers, fuzz 500/0): control-flow forms, match guards/ranges, error/try/except
08d42609 2026-12-02 compl_stable = fixpoint build: module identity by canonical path (fixes duplicated modules / the 'comparison anomaly'); lang 174/174, ssa 174, python layers green
0fabe40a 2026-12-02 compl_stable = fixpoint build: pipe, named args, asserts; lang 177/177 ssa 177 python green fuzz 400/0
67845d72 2026-12-02 compl_stable: $test/--test; lang 178/178 ssa 178 python green
2026-12-02 compl 128-bit atomics (for __pipeline__): `__atomic_cas128__(ptr p, uint64 exp_lo, uint64 exp_hi, uint64 new_lo, uint64 new_hi) -> bool`; `__atomic_cas128_old__(p, exp_lo, exp_hi, new_lo, new_hi, ptr out) -> bool` (old 16 bytes stored at out: out[0]=lo, out[1]=hi); `__atomic_load128__(p, ptr out) -> void`; `__atomic_store128__(p, lo, hi) -> void`. x86-64 lock cmpxchg16b; p must be 16-byte aligned (misaligned = ud2 trap, exit 132 as SIGILL); memory must be writable. Carried through DCVBF as processor services (namespace 2 ordinals 3..6), docs/platform/dcvbf/26 row R8-VBF-13. Tests lang/atomic_128, atomic_128_misaligned.
913e86be 2026-12-03 compl_stable = fixpoint build: const generics, trait objects, derive (recovery fix); lang 201/201 ssa 201 python layers green fuzz 500/0
9be4578a 2026-12-03 compl_stable = fixpoint build: $states and block-layout state machines, decorator hooks, === / !== / <== / >==, ns/us/ms/s literals; seed tables enlarged (compiler had passed 1024 functions); lang 206/206 ssa 206 python layers green fuzz 500/0
5b5afd07 2026-12-03 compl_stable = fixpoint: formatted strings; lang 207/207 ssa python green fuzz 500/0
9eb3cb74 2026-12-03 compl_stable = fixpoint: slices; lang 209/209 ssa python green fuzz 500/0
4f945a9b 2026-12-03 compl_stable = fixpoint: variadics; lang 210/210 ssa python green fuzz 500/0
628dd65d 2026-12-03 compl_stable = fixpoint: generators; lang 211/211 ssa python green fuzz 500/0
482c668a 2026-12-03 compl_stable = fixpoint: lifetimes, moves, escape checks; lang 219/219 ssa python green fuzz 500/0
80f82544 2026-12-03 compl_stable = fixpoint: unsafe/extern/asm; lang 222/222 ssa python green fuzz 500/0
92ce3d14 2026-12-03 compl_stable = fixpoint: atomic and vector types; lang 223/223 ssa python green fuzz 500/0
6f4d2e23 2026-12-03 compl_stable = fixpoint: routines with suspension; lang 226/226 ssa python green fuzz 500/0
eda5d016 2026-12-03 compl_stable = fixpoint: $select and channel operators; lang 227/227 ssa python green fuzz 500/0
75de7526 2026-12-03 compl_stable = fixpoint: numeric and collection dtypes; lang 231/231 ssa python green fuzz 500/0
ee88eed1 2026-12-03 compl_stable = fixpoint: bypass tags (refuse/report/check/permit checks), $std imports, widening; lang 234/234 ssa python green bypass 110/0 fuzz 500/0 (layers run one at a time)
fa1d209b 2026-12-03 compl_stable = fixpoint: $sys_call, len/ptr, large frames; lang 238/238 ssa python green bypass 110/0 fuzz 500/0
3b3b65c8 2026-12-03 compl_stable = fixpoint: sync tags (generated at wait scope task, containers refused); lang 242/242 ssa python green (tree 90/0 dcvbf 177/0 bypass 110/0 sync 99/0) fuzz 500/0
50611197 2026-12-03 compl_stable = fixpoint: syscall signatures, derive diagnostics, --with and numeric seed words; lang 243/243 ssa python green fuzz 500/0
dbf0e29c 2026-12-03 compl_stable = fixpoint: certificate trust fails closed, module level $static/$buf, library causes, float members; lang 246/246 ssa python green (vc 62/0 dual 59/0) fuzz 500/0
62c4b12a 2026-12-03 compl_stable = fixpoint: saturating_cast, truncating remainder, uint64 conversion trap, --compiler-library, faster large imports; lang 248/248 ssa python green (library 3/0) fuzz 500/0
9adcc38b 2026-12-03 compl_stable = fixpoint: addresses in global initial values, callable function globals, constant-argument crash; lang 251/251 ssa python green fuzz 500/0
22756501 2026-12-03 compl_stable = fixpoint: crash on defer before a returning match fixed; lang 252/252 ssa python green fuzz 500/0
b36189b2 2026-12-03 compl_stable = fixpoint: stmac guards, fn types, sqrt/fabs, top-bit literals; lang 255/255 ssa python green fuzz 500/0
0be768fc 2026-12-03 compl_stable = fixpoint: facade children, text with byte slices; lang 257/257 ssa python green fuzz 500/0
5fb5c2d6 2026-12-03 compl_stable = fixpoint: literal complements; lang 259/259 ssa python green fuzz 500/0
2b7315dc 2026-12-03 compl_stable = fixpoint: facade build list lines; lang 259/259 ssa python green fuzz 500/0
2026-12-03 compl: nested match scrutinee fault fixed; constant time level; vfmt recovery trees; pool blob. compl_stable = res_123 (lang 271/271, layers and fuzz green).
2026-12-03 compl: entry signatures and $main block; VF-04 (program sources), VF-06, VF-08. compl_stable = res_127 (lang 287/287, layers and fuzz green; build_front, tools and vre programs build).
2026-12-03 compl: VF-02, VF-03, VF-05 for program sources, $list.clone/release, raw rules crash on generated modules fixed. compl_stable = res_129 (lang 300/300, layers and fuzz green).
2026-12-03 compl: a main declared without a body is refused by name again (internal verification error since the entry wrapper); @repr(packed)/align and @align/@section and the like refused by name; $sizeof(T), offset_of, [v; n], compound shifts. The status line for res_129 above said the fuzzer was clean: it was not (1 failure of 500, this one); compl_stable = res_133 (lang 306/306, layers, fuzz 500/0).
2026-12-03 compl: $build constructors, scalar trait impls, E0596 in program sources, container rules in the crypto libraries (BLAKE3 dev trap fixed), VF-11. compl_stable = res_140 (lang 314/314, layers, fuzz 500/0).
2026-12-04 compl: boot kernel programs compile in 8-29 s (large zeroed globals no longer stored; faster SHA-256), void payload bindings, VF-27 stack probing, VF-29 shared references in fields and changing methods, boot_boot claim. compl_stable = res_149 (lang 323/323, layers, fuzz 500/0).

2026-12-04 compl: `$impl` methods on types of other modules (also `str`), `&[T]` slices read only in program sources, `&x` accepted as `&mut T` in the toolchain tree, word-wise `secure_zero`, closures in lists no longer crash (refused when captures would leave the frame), named functions accepted as `Fn(..)` values. compl_stable = res_157 (lang 338/338 after one expected message was updated, layers, fuzz 500/0; tools, front, launcher, registry, seal and priority boot tests build and run).

## 2026-12-04 elements and calls, views, stores, dictionary seeds, list releases
- The element of an assignment target, of a receiver and of a reference argument is addressed after the calls that may move it (was a segmentation fault).
- Stores into fields and elements follow the move and second name rules of assignments; elements behind fields held by reference block growth and changing methods.
- Reading views stay reading views through plain "[T]" variables and parameters in program sources.
- "$dict" and "$set" hashes are seeded per table. The automatic list release pass covers more cases and checks its buffers exactly.
- "--library-copies" lists "<- *reference" copies of containers in the libraries of the tree.
- Priority kernels: the error registry assembles again (one name per code in __vetragot__, shared numbers for the two budget codes).
- Integer "/" (true division in the conventions) is being brought in by stages: program sources are refused with a diagnostic that names "//", div_trunc/rem_trunc and the cast; the libraries and tools of the tree still truncate (--integer-slash lists them). The float result follows once they are migrated.
