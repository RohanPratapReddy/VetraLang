#!/bin/sh
# build_unit.sh UNIT OUTPUT : compile one test unit of the network_protocols suite (core group modules url_tools, http_servers, mail_protocols, legacy_net_clients; path A of vtest.sh).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../../" && pwd)
[ "$#" -eq 2 ] || { echo "usage: build_unit.sh UNIT OUTPUT" >&2; exit 2; }
[ -x "${BOOT_COMPILER:-}" ] || { echo "build_unit.sh: BOOT_COMPILER is not an executable" >&2; exit 2; }
exec sh "$HERE/../../../tools/boot_vpi.sh" "$1" -o "$2" --arena-mb "${ARENA_MB:-64}" --root sc="$VETRA/std/core" --root sf="$VETRA/std/file" --root sn="$VETRA/std/net" --root cr="$VETRA/std/crypto" --root bt="$VETRA/platform/vdk/lib" --root tk="$VETRA/tests/stdlib/support/text" --root ik="$VETRA/tests/stdlib/crypto/secure_transport/tls_session/kit"
