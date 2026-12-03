# Next steps

1. Build the compiler and record a baseline for every library file (`tools/local_compile/`).
2. Fix shared files first: `_base/errors/errors.vtra`, then whatever most other files import. Rerun the baseline after each batch.
3. Rerun the kernel suites after the move; run the compiler layers.
4. Replace the old `$sys_call` form (69 files) or add support for it in the compiler; add `_base/math/decimal_float`.
5. Clean the ledger (unmapped, duplicate and misfiled rows) so completeness can be measured.
6. Only then write the missing code, area by area, compiling each batch.
7. Behaviour tests and security review (VNDI cryptography first).

## Open decisions for the owner
- Commit or hold the four `_base/math/kernel` files.
- Accept or revert the weak ledger path rewrites.
- Shared sub-domain and operand rules across the language lowering sets.
- Sync tag open questions.
