Continue the Vetra compile and fix work on branch `staging`. Read `docs/audit/README.md` and the pages it links, then `tools/local_compile/README.md`.

1. Build the compiler with `tools/local_compile/build_compiler.sh`. Report failures before changing anything.
2. Run `tools/local_compile/check_library.sh` for a baseline. Group failures by cause and by most-imported file.
3. Fix in the order of `docs/audit/next-steps.md`. Compile after every batch and keep the pass count in `docs/audit/`.
4. Do not claim completeness from name matches. Never replace missing behaviour with imitation results: fail closed.
5. Follow the repository conventions in `docs/conventions/`. Stage only your own paths, commit in small batches, push to `staging`, never force.
