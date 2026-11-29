# VBF TRANSPORT OVER THE UNIFIED VALUE CONTAINER

- **NOTE**: Status **SPECIFIED, not built in this tree**; planned as `vetra/platform/vbf/transport` (the package) and `vetra/platform/vdk/pipeline/transport.vtra` (the pipeline entry points); targeted tests in `vetra/tests/platform/vbf` (`check_transport.vtra`, `transport_cli.sh`). Implements owner decision 3 of [`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md): the container is the common format for communication and transfer, so a VBF module, the chunks of the stream form, a VMAR image or a code segment that leaves a process for distributed computing travels as container values with seal and encryption, bounded decoding and the VBF verifier as the last gate, without re-encoding a byte of the VBF image.

## Table of Contents

1. [What Travels and What Does Not Change](#1-what-travels-and-what-does-not-change)
2. [Threat Model](#2-threat-model)
3. [The Message](#3-the-message)
4. [Protection Modes](#4-protection-modes)
5. [Frames, Manifest and Deduplication](#5-frames-manifest-and-deduplication)
6. [Receiving: Order of the Checks](#6-receiving-order-of-the-checks)
7. [Work Unit Messages](#7-work-unit-messages)
8. [Limits and Performance](#8-limits-and-performance)
9. [Pipeline Entry Points and the Loader](#9-pipeline-entry-points-and-the-loader)
10. [Status](#10-status)
11. [UVCF 8-Byte Header Factoring, Wrappers & 64-Bit Word Streams](#11-uvcf-8-byte-header-factoring-wrappers--64-bit-word-streams)
12. [Cross-Links](#12-cross-links)

---

# 1. What Travels and What Does Not Change

The VBF image is the **payload**: bytes inside a byte run of the container (domain 0, subtype 1, `N = 8`). The container wraps the image and never rewrites it, so everything that depends on VBF bytes stays valid on every hop: the leaf, core and full hashes ([`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md)), the seal manifest binding of that document (core hash and size), the canonical form ([`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md)) and the chunk checks and function hashes of the stream form ([`25-streaming-merge-and-async-pipeline.md`](25-streaming-merge-and-async-pipeline.md) Sections 1 to 3). Decision D13 of the container document applies: an existing format with its own hashes keeps its bytes; only the framing is replaced.

| Image form | Frames follow | Identity of the finished image |
| :--- | :--- | :--- |
| 0 canonical module (`.vbf`) | header and section table, then every section (stored bytes, a VLZ section stays compressed) | VBF core hash (header bytes 32 to 63), recomputed by the verifier |
| 1 stream form | the 96 byte stream header, then every chunk: function record `FREC`, declaration index `DIDX`, instance `INST`, link segment `ELNK` / `INOD`, other sections, trailer `TRLR` (merge output is the same form) | the core hash of the stream (the trailer counts and hashes are checked by the view) |
| 2 blob | fixed size slices of opaque bytes: a VMAR image, a DCVBF container, a code segment | SHA-256 of the whole blob |

A frame never exceeds `frame_bytes` (at most 262144) and is never empty; a large section or chunk is several frames. At most 256 frames per image.

# 2. Threat Model

| Attacker | Capability | What stops it |
| :--- | :--- | :--- |
| network observer | reads bytes | encryption mode (ChaCha20-Poly1305); only the fixed headers, counts and key references are readable |
| active network attacker, no key | flips, truncates, extends, splices, reorders, replays, downgrades | the strict decoder of the profile (every non canonical byte is an error), the seal or the AEAD tag over every byte including the headers, the mode policy of the receiver (no downgrade to plain, no unexpected wrapper), the strictly increasing counter per sender (replay), the frame rules (duplicate, order), the frame address of the manifest |
| hostile sender with a valid key | sends well formed but malicious content | resource limits of the untrusted class (`2^26` bits, `2^23` bits per chunk, depth 16, 4096 children), at most 256 frames and an image bound `max_bytes` fixed by the receiver before any byte is stored, content addresses checked per frame, and the full VBF verifier at the canonical level (or the strict stream view) before the image is accepted; the identity named by a job must match |
| hostile sender, framing bypassed | frames a tampered stream itself (frames are intact, the content is not) | the strict stream view rejects the first chunk whose check fails; a stream that never closes its trailer is never accepted |
| key reuse | the same nonce twice | nonce = `[sender id: 4][counter: 8]`, the counter is incremented by every message and a replayed counter is refused before the AEAD result is used |

Out of scope: traffic analysis (message sizes are visible), denial of service by volume (the receiver bounds work per message and per image, not bandwidth), key distribution (a key is addressed by a 16 byte reference; the caller owns the key store), forward secrecy, a public key signature trailer (see Section 10). A plain mode exists for local, already trusted channels: it authenticates nothing except that a frame matches the address of its manifest, and a manifest is only as trustworthy as the channel.

# 3. The Message

One shape for every message. A struct (domain 5, sequential, `K = 1`) with five children:

| # | Child | Container code | Content |
| :-: | :--- | :--- | :--- |
| 1 | meta | uint scalar run `(0, 3, 64)`, `K = 12` | magic `0x56585054` and version `1` in word 0, kind, sender id, counter, stream or job id, seq, total, offset, part kind, aux a, aux b, total bytes |
| 2 | refs | address run `(7, 2, 328)`, `K` records | content hash references `[algorithm 1][SHA-256: 32][length: u64]`, 41 bytes each |
| 3 | text a | utf8 `(2, 0, 8)` | target triple, error text, supported triples |
| 4 | text b | utf8 `(2, 0, 8)` | dictionary or kit id, error name, kit ids |
| 5 | payload | byte run `(0, 1, 8)` | frame bytes, result bytes, arguments; a chunk chain (`continued` bit, forced chunk size) when it exceeds the chunk limit of the profile |

Kinds: 1 manifest, 2 frame, 3 want, 4 job, 5 result, 6 error, 7 capability, 8 acknowledgement. A message with another magic, version, kind, child order or any trailing data is refused. The profile is the **bytes layout** (byte aligned, big endian: the canonical form of the container, Section 8 of its document) in the **untrusted** limit class; sender and receiver must agree on `chunk_bits` (default `2^23`, minimum 4096, a multiple of 8) because the size of the chunks of a chain is forced by it.

# 4. Protection Modes

The receiver's mode is a **policy**: a message whose protection differs is refused before any key is used.

| Mode | Bytes on the wire | Provides |
| :-: | :--- | :--- |
| 0 plain | the struct | frame addresses only |
| 1 sealed | struct, then the seal trailer (`[key reference: 16][HMAC-SHA-256 tag: 32]`, key `HMAC(key, "value-seal-v1" || key reference)`) | integrity and origin; a router can verify and forward |
| 2 encrypted | AEAD wrapper (`[key reference][nonce: 12][ciphertext][tag: 16]`, the associated data is the whole wrapper header) around the struct | confidentiality and integrity |
| 3 both | the wrapper of mode 2, sealed | a hop checks the seal without the encryption key; the end point decrypts |

Mode 3 order: the sealed flag is set **after** the AEAD tag was made (the flag is a bit of the header that the tag covers), so the receiver, after the seal check, clears that one bit, opens the wrapper and restores it; the seal covers the flag, so nothing is lost. The two keys are separate (`seal_key`, `enc_key`) with their own references; the reference found in the message must equal the receiver's (`ERR_VBF_TRANSPORT_KEY_REFERENCE`), the codec binds it into the seal key derivation as well. An encrypted wrapper is one dense segment, so an encrypted message is bounded by the chunk limit of the profile: frames of encrypted transfers are cut accordingly.

# 5. Frames, Manifest and Deduplication

The sender cuts the image at structural boundaries (Section 1) and gives every frame an **address**: the SHA-256 of its bytes. The **manifest** message lists the addresses and lengths in order (`K` references), the form, the total size and the frame count. Frames are then sent as frame messages, each carrying its own address in `refs`, its index in `seq`, its offset and part kind (head, section, function record, declaration index, instance, trailer, link, blob). The receiver:

* takes every frame it already holds (content store keyed by address) from the store and asks only for the rest (`want`: the missing addresses; the sender answers each with the frame found by address). A module whose frames are all known completes from the manifest alone;
* accepts the next missing frame only (`seq` must be the first frame not yet held): a lower or held `seq` is a duplicate, a higher one is out of order;
* writes the frame into the image buffer in place and caches it in the store.

The stream form is verified **while it arrives**: the incremental stream view consumes every complete chunk of the contiguous prefix, so a function record is checked (check bytes, `lhash`, declaration order) as soon as its frames are in, before the later frames are fetched. A chunk cut across two frames is simply not yet visible.

# 6. Receiving: Order of the Checks

1. profile bounded decode of the outer header (truncated input, reserved bits, limits, canonical encoding);
2. policy: sealed and encrypted flags equal the receiver's mode;
3. seal: structure walk, then HMAC in constant time (modes 1 and 3), key reference;
4. AEAD open into the receiver's scratch (modes 2 and 3), the tag before any plaintext byte is released; the plaintext is walked with the same limits and must be exactly the inner value;
5. fields: the five children in order with exact container codes, magic, version, kind, sizes within the caller's buffers;
6. **replay**: `(sender, counter)` strictly increasing per sender; the table is updated only now, after authentication (an unauthenticated message never moves a counter);
7. stream rules: known stream, in range, not a duplicate, the next missing frame, length, offset, SHA-256 equal to the manifest address (and to the address in the message);
8. when the last frame is in: VBF reader hashes (leaf, core, full, `V1.11`, `V1.12`), then the verifier at the canonical level (form 0), or the strict stream view with a closed trailer covering exactly the received size (form 1), or the blob address (form 2);
9. the identity a job named (VBF core hash, or blob address) equals the identity found.

Only after step 9 does the image count as accepted. A rejected frame (steps 1 to 7) leaves the stream open; a rejected image (steps 8 and 9) drops the stream. Errors are registered (`E14930` to `E14959`, [`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md)); codec errors (`E14900` to `E14929`) pass through unchanged.

# 7. Work Unit Messages

All of them are messages of Section 3; the meta words carry:

| Message | Fields |
| :--- | :--- |
| job | stream = job id, seq = entry function uid, total = flags (bit 0: stream form), offset = module size, part kind = image form, aux a = minimum VBF minor, aux b = memory limit (MiB), total bytes = deadline (ms); refs[0] = module core hash and size; text a = target triple; text b = dictionary or kit id; payload = argument bytes |
| result | stream = job id, seq = status, total = result kind, offset = length; refs[0] = SHA-256 of the result bytes (checked on receipt); payload = result bytes |
| error | stream = job id, seq = registered error code (checked against the known bands: value container, transport, pipeline), total = detail uid; text a = message; text b = the registered variant name |
| capability | stream = request id, seq = feature bits (stream form, VLZ, sealed, encrypted, blob), total = max frame bytes, offset = max image bytes, part kind = frames in flight; text a = supported triples; text b = kit ids |
| acknowledgement | stream = stream id, seq = next frame needed, total = frames held, offset = bytes held, aux a = status of the last message |

A job whose target triple is not one of the ten targets of [`../vdk/10-multi-target-compilation-and-target-matrix.md`](../vdk/10-multi-target-compilation-and-target-matrix.md) is refused by the pipeline on both sides.

# 8. Limits and Performance

* No per message allocation: every buffer is the caller's; the codec checks each length against the buffer before any copy or scan.
* One pass per layer: structure walk (`O(size)`), HMAC or AEAD (`O(size)`), one copy of the payload out of the container; the image is written once into its final place. The VBF hashes are computed once, by the verifier, at the end.
* Frames are the unit of deduplication and of the incremental stream check; `frame_bytes` trades message overhead (about 150 bytes per frame in the sealed modes) against dedupe granularity.
* Bounds: 256 frames, 262144 bytes per frame, `max_bytes` per image (policy), 16 senders in the replay table, content store of 128 frames and 256 KiB.

# 9. Pipeline Entry Points and the Loader

`vdk_pipeline_send(limits, keys, tx, image, form, triple, kit, entry, frame_bytes, out, &out_len)` builds one byte string: the job, the manifest and the frames, each prefixed by a 32 bit big endian length. `vdk_pipeline_receive(rx, store, keys, limits, bufs, input, image, &job, &image_len)` reads such a string, checks the job (its target must be known), makes the job's module hash the identity of the stream and returns the accepted image. `vdk_pipeline_result` builds a result message. No socket is involved; `transport_main.vtra` is a driver over standard input and output (a pipe, `ssh` or a socket relay carries the bytes), and it is what `transport_cli.sh` exercises.

For the VM loader ([`../vvm/4-loading-linking-verification-and-initialization.md`](../vvm/4-loading-linking-verification-and-initialization.md) Section 2.2, bytes received over a network): the loader takes the image that `vdk_pipeline_receive` returns, which has already passed the seal, the frame addresses, the VBF reader hashes and the verifier at the canonical level, and treats it as an image read from disk for every later check (the 13 verifier checks of the VM run on the lowered form as usual). A seal manifest of [`../seal/`](../seal/1-overview-goals-and-threat-model.md) that binds `vbf_core_hash` is satisfied by the job's module hash: the transport compares it with the recomputed core hash (step 9).

# 10. Status

Built and tested: the message, the four modes, chunk chains, split of modules, streams and blobs, manifest, frames, want, deduplication store, replay, order, bounded receiver, the incremental stream view, the verifier gate, the work unit messages, the pipeline entry points and the driver. Not built: a public key signature trailer (the seal is HMAC with a shared key), key stores and key rotation (a key is passed in with its reference), an out of order window (a transport that reorders needs the ordered per stream delivery of a TCP like channel), flow control and retransmission, a socket plumbing test (optional; the driver is pipe ready), compression of frames, receiving several streams at once. Details in `docs/.vetra/platform/vbf/transport/GAPS.md`.

# 11. UVCF 8-Byte Header Factoring, Wrappers & 64-Bit Word Streams

1. **8-Byte Header Factoring (`../../conventions/unified-value-container-format.md`)**: Homogeneous container payloads—including `CNST`/`DATA` bulk pools, tensors, weights, images, audio, `INOD`/`ELNK` flat DAG arrays, `RTX1`/`RTX2` text runs, and `FPAY` blobs—use the 8-byte factored header `[Count Header:32 (run_meta:16 | B:16) | Value Header:32 (mode, domain, subtype, flags, N)] + K` in `B` bits `+ K * N` payload bits, yielding zero per-element header overhead.
2. **`run_meta` Wrapper Bits**:
   - Bit 5 `compressed=1`: wraps payload as `[codec:16][raw_length:64][frame]` over the VVM codec catalog (Zstd, VLZ `dict_id=0/1/2`, LZ4, neural codecs), enforcing the pre-allocation `raw_length` bound and `1024×` decompression ratio cap before allocating scratch buffers.
   - Bit 6 `encrypted=1` and bit 7 `sealed=1`: align with the container-level protection modes (Section 4).
3. **64-Bit Bytecode Runs (`Domain 26` Subtype `3`)**: In addition to opaque byte runs (`(0, 1, 8)`), unified 64-bit VBF/DCVBF word streams (`[Byte 7 Classifier:8 | Bytes 6..4 Header:24 | Bytes 3..0 Payload/IDs:32]`, `.dmp/.vbf/operational-bytecodes-v14.xlsx`) travel natively as UVCF `Domain 26` subtype `3` (`N = 64`), preserving `0x84` container words, `SEMH` analytical signatures, and `GRPH`/`INOD`/`ELNK`/`GRAD` DAG segments without re-encoding.

# 12. Cross-Links

[`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) · [`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) · [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) · [`21-security-considerations.md`](21-security-considerations.md) · [`25-streaming-merge-and-async-pipeline.md`](25-streaming-merge-and-async-pipeline.md) · [`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md)
