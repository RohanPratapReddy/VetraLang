#!/bin/sh
# oracle_lcg.sh SEED COUNT : print COUNT values of the generator of lcg.vtra for SEED, one per line, computed by gawk with arbitrary
# precision integers (an implementation independent of the Vetra code). Used to write expectation files.
SEED=$1; COUNT=$2
exec gawk -M -v seed="$SEED" -v n="$COUNT" 'BEGIN { m = 2^64; x = seed; for (i = 0; i < n; i++) { x = (x * 6364136223846793005 + 1442695040888963407) % m; printf "%d\n", x } }'
