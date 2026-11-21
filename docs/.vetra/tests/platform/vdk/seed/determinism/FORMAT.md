# tests/platform/vdk/seed/determinism : the output is a pure function of the source text (master 15.4)

25 programs from `../end_to_end` (listed in `run.sh`: `PROGS`) are compiled once as the reference image. Every scenario below
must give a file that is `cmp`-identical to the reference and has mode exactly 0755:

repeat x3 (second/third compile into the same path) - overwrite of an existing 1 MiB file with mode 0600 - `env -i` -
a 120 KB hostile environment (LC_ALL/TZ/many variables) - other working directory (absolute paths) - relative and `./..`
paths for source and output - a different source file name - output path with spaces - umask 000/077/777 - TMPDIR existing /
missing - `setarch -R` (ASLR off) - `taskset -c 0` - CRLF line endings (sources that contain no CR already) - extra leading
comment/blank lines - `--arena-mb` 17/33/64 - closed stdin and `/dev/urandom` as stdin - source with an old mtime and mode 0444.

Additionally: two different programs must give different images (the comparison is not vacuous) and a failing compile leaves
no output file and prints the same diagnostic text under a different cwd/environment.
Counted: 25 programs x 29 scenarios = 700+ comparisons. `DETERMINISM_QUICK=1` restricts to 4 programs.
