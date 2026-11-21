#!/bin/sh
# make_driver.sh IN OUT : the driver of the executor with the debugger attached. IN is tests/platform/vvm/vbf_interpreter/vbfx_main.vtra, OUT the same text with the flag --debug=SCRIPT
# (the script file is read, the debugger of platform/vvm/debugger/executor attaches before vx_run and prints the transcript to standard output; debug flags exclude machine code).
# The edit is by anchor lines of IN; a missing anchor stops the run.
IN=$1; OUT=$2
for a in 'import: \$vbf::verifier;' 'buf\[uint8:4096\] mf_hdr;' 'var: uint64 fromtext <- 1;' '"--hook-count"' 'mf_facts.debug_flags <-' 'no entry function' 'r <- vx_run(uid as uint64);'; do
    grep -q "$a" "$IN" || { echo "make_driver: anchor missing: $a" >&2; exit 1; }
done
sed -e 's|^\$import: \$vbf::verifier;|&\n$import: $dbx::executor;|' \
    -e 's|^\$buf\[uint8:4096\] mf_hdr;|&\n$buf[uint8:262144] mf_dbs;|' \
    -e 's|^    \$var: uint64 fromtext <- 1;|&\n    $var: uint64 dbgn <- 0;\n    $var: uint64 dbgmode <- 0;|' \
    -e 's|^        } \$else \$if (mf_has(mf_cmd\[0:cn\], tstart, tl, "--hook-count")) {|        } $else $if (mf_has(mf_cmd[0:cn], tstart, tl, "--debug=")) {\n            $var: uint64 qd <- 0;\n            $while (qd < tl - 8) { mf_path[qd] <- mf_cmd[tstart + 8 + qd]; qd += 1; }\n            mf_path[qd] <- 0;\n            dbgn <- mf_read_file(mf_path[0:4096], mf_dbs[0:262144]);\n            $if (dbgn == 0xFFFFFFFFFFFFFFFF) { $ret mf_fail("vbfx: ERR_DBGX_SCRIPT_REFUSED", 2); }\n            dbgmode <- 1; noinstall <- 1;\n&|' \
    -e 's#mf_opts.max_steps != 0) as uint64;#mf_opts.max_steps != 0 || dbgmode != 0) as uint64;#' \
    -e 's|^\(    \$if (uid < 0) { \$ret mf_fail("vbfx: no entry function", 120); }\)|\1\n    $if (dbgmode != 0) { dbx_session_start(mf_dbs[0:dbgn], uid as uint64); }|' \
    -e 's|^\(    r <- vx_run(uid as uint64);\)|\1\n    $if (dbgmode != 0) { dbx_session_end(r); }|' "$IN" > "$OUT"
