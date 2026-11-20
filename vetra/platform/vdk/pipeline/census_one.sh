#!/bin/sh
# census_one.sh SET FILE : one line of the census of vdk_pipeline_census.sh (environment HERE, VETRA, OUT, BOOT_COMPILER, VDK_PIPELINE_BIN from the caller).
set=$1; f=$2; k=$(printf '%s' "$f" | cksum | cut -d' ' -f1)
rel=${f#"$VETRA"/}
sh "$HERE/vdk_pipeline_build.sh" "$f" "$OUT/$k.elf" 2> "$OUT/$k.err"; rc=$?
case $rc in
    0) front=ok; lower=ok; reason=-;;
    1) front=err; lower=skip; reason="line $(head -n 1 "$OUT/$k.err" | cut -d' ' -f3): $(head -n 1 "$OUT/$k.err" | cut -d' ' -f4-)";;
    *) front=ok; lower=err; reason=$(head -n 1 "$OUT/$k.err" | cut -d' ' -f4-)
       case $reason in 'entry function not found') lower=skip; reason='no main (library unit)';; esac;;
esac
run=skip
if [ "$rc" -eq 0 ] && grep -q '^\$fn:"main"' "$f"; then
    if "$BOOT_COMPILER" "$f" -o "$OUT/$k.ref" --arena-mb 64 > /dev/null 2>&1; then
        ( ulimit -v 1048576; timeout 10 "$OUT/$k.elf" < /dev/null > "$OUT/$k.o1" 2>&1; echo $? >> "$OUT/$k.o1"
          timeout 10 "$OUT/$k.ref" < /dev/null > "$OUT/$k.o2" 2>&1; echo $? >> "$OUT/$k.o2" ) 2>/dev/null
        if cmp -s "$OUT/$k.o1" "$OUT/$k.o2"; then run=same; else run=differ; fi
    fi
fi
rm -f "$OUT/$k.elf" "$OUT/$k.ref" "$OUT/$k.o1" "$OUT/$k.o2" "$OUT/$k.err"
echo "$set|$rel|$front|$lower|$run|$reason"
