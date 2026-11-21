# vbf_stream: interfaces and conventions

Facade `../stream/vpi.vtra` (import `$vbf::stream`), parts frame, writer, view; level one; docs/platform/vbf/24 and 25 sections 1 to 3. Compile with `--root vbf=<vetra>/platform/vbf --root sc=<vetra>/std/core`.

Exports: all of the parts. Layout of a chunk: kind ULEB, flags u8 (bit 0 OPTIONAL, compression bits refused), length ULEB, payload, check (first four bytes of SHA-256 of the payload). Stream header: the 96 bytes with minor 1, flags STREAM, required STRM (GENI added with the first instance).
FREC payload: SLEB uid delta from the previous record, ULEB signature, flags u8 (bit 0 stub, bit 1 body holds remappable ids), 16 byte lhash, body. lhash = SHA-256("vbf/lhash" 00, ULEB uid, ULEB sig, flags, body)[0..16]; chash = SHA-256("vbf/chash" 00, body).
DIDX ops: 0 declare (kind, signature, flags), 1 define (uid, chunk sequence, lhash), 2 poison (uid, code, anchor), 3 instance (uid, generic, INST row), 4 supersede, 5 resolve (uid, target; the number is assigned here, the document names the record without one).
TRLR: counts (chunks, declarations, defines, poisons, instances, records), core hash, full hash, complete byte, optional fix-up index (inode, chunk sequence). Hashes: leaf of every chunk (kind, flags and 1, payload) as in the section hashes.
Statuses: V25.01 check, V25.02 flags, V25.03 compression, V25.04 kind or op, V25.05 later pool entry, V25.06 declare before use, V25.07 header field, V25.08 minor, V25.09 data after the trailer, V25.10 lhash, V25.11 trailer counts, V25.12 trailer hashes; V9.02 body (strict read).
