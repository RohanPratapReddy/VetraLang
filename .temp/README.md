# .temp: work for a session on a machine with a GPU

Start Claude in the root of this repo (branch `staging`) on the laptop (RTX 4070, 8 GB) and say:
"read .temp/README.md and docs/audits/gpu-par-for-handoff.md, then do the procedures in .temp/laptop/procedures in order, fix what fails, and make commits online".

Contents
- `laptop/procedures/` numbered shell scripts: build, smoke test, PTX check, launcher checks, benchmark. Each prints PASS or FAIL lines and says what to read when it fails.
- `laptop/programs/` the sample programs the procedures compile.
- `laptop/tests/` the tests of the same feature that already pass on the VPS (copies of what is in `tests/`, so that you see what is expected) and the stand-in launcher.
- `docs/audits/gpu-par-for-handoff.md` the design, the files, what was never run, what to look for, the fix order.

Rules that apply (from the owner): commit own files by path and push `staging` only; never merge, never push `main`; scratch under a folder in the home directory's `.tmp`, not `/tmp`; no numbers/phase/plan wording in names inside `vetra/`; every test run shows a progress bar (tests/progress.sh).
When everything passes, delete this folder in a commit of its own.
