#!/bin/sh
# run.sh : compares what the firmware parsers read from THIS host with independent tools (dmidecode for SMBIOS, od for the raw ACPI table bytes); a facility the host lacks is reported as SKIP.
# Needs read access to /sys/firmware (root). BOOT_COMPILER as in the other run.sh files; otherwise the bootstrap compiler is built in a scratch directory.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
export LC_ALL=C
RUN=$(mktemp -d "${TMPDIR:-/tmp}/fwhost.XXXXXX") || exit 99
trap 'rm -rf "$RUN"' EXIT
if [ -z "${BOOT_COMPILER:-}" ]; then
    PRIM=$(sh "$VETRA/platform/vdk/seed/build.sh" release "$RUN/prim") || { echo "run.sh: primitive build failed"; exit 1; }
    "$PRIM" "$VETRA/platform/vdk/compiler/unit/compiler.vtra" -o "$RUN/boot" --arena-mb 64 || { echo "run.sh: compiler build failed"; exit 1; }
    BOOT_COMPILER=$RUN/boot
fi
export BOOT_COMPILER
sh "$HERE/../build_unit.sh" "$HERE/dump.vtra" "$RUN/dump" || { echo "run.sh: build failed"; exit 1; }
"$RUN/dump" > "$RUN/out" || { echo "run.sh: dump failed"; exit 1; }
fail=0; pass=0
get() { awk -v k="$1" '$1 == k { sub(/^[^ ]+ /, ""); print; exit }' "$RUN/out"; }
check() { if [ "$2" = "$3" ]; then pass=$((pass + 1)); echo "ok $1"; else fail=$((fail + 1)); echo "FAIL $1: parser '$2' oracle '$3'"; fi; }
if [ "$(get smbios_major)" = "" ]; then echo "SKIP smbios (no /sys/firmware/dmi on this host)"
elif command -v dmidecode > /dev/null 2>&1; then
    check bios_vendor "$(get bios_vendor)" "$(dmidecode -s bios-vendor)"
    check bios_version "$(get bios_version)" "$(dmidecode -s bios-version)"
    check bios_date "$(get bios_date)" "$(dmidecode -s bios-release-date)"
    check system_manufacturer "$(get system_manufacturer)" "$(dmidecode -s system-manufacturer)"
    check system_product "$(get system_product)" "$(dmidecode -s system-product-name)"
    check system_version "$(get system_version)" "$(dmidecode -s system-version)"
    check processors "$(get processors)" "$(dmidecode -t 4 | grep -c '^Processor Information')"
    check memory_devices "$(get memory_devices)" "$(dmidecode -t 17 | grep -c '^Memory Device')"
    check smbios_version "$(get smbios_major).$(get smbios_minor)" "$(dmidecode -t 0 | awk '/^SMBIOS/ { print $2; exit }')"
else echo "SKIP smbios (no dmidecode)"; fi
T=/sys/firmware/acpi/tables
if [ "$(get acpi_tables)" = "" ]; then echo "SKIP acpi (no $T on this host)"
elif command -v od > /dev/null 2>&1; then
    check acpi_table_count "$(get acpi_tables)" "$(ls "$T" | grep -c -v -E '^(data|dynamic)$')"
    [ -r "$T/FACP" ] && check fadt_pm1a_control "$(get fadt_pm1a_control)" "$(od -An -tu4 -j64 -N4 "$T/FACP" | tr -d ' ')"
    [ -r "$T/HPET" ] && check hpet_base "$(get hpet_base)" "$(od -An -tu8 -j44 -N8 "$T/HPET" | tr -d ' ')"
fi
echo "host oracle: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
