# Hash module: status of every section of std-hash-library.md

Status words: `done` (available subset of the section is built and tested), `subset` (part built, the rest named), `blocked-by-rung` (needs a language feature the bootstrap compiler lacks), `blocked-by-oracle` (writable but no independent oracle exists on the host, so it is not shipped untested), `informative`. Rungs are those of the language ladder (`2a` payload enums and `$match`, `2f` floating point, `3a` generics and traits, `5` classes and ownership).

| Section id | Topic | Status | Notes |
| :--- | :--- | :--- | :--- |
| std-hash-library#table-of-contents | contents | informative | |
| std-hash-library#1 | architecture, sub-namespaces | informative | the folder `hash/` mirrors the sub-namespaces |
| std-hash-library#1.1 | which hasher for which job | informative | |
| std-hash-library#2 | traits (heading) | subset | see 2.1 to 2.3 |
| std-hash-library#2.1 | `Hasher`, `BuildHasher` | subset | write helpers (little endian, `0xFF` string terminator, idempotent `finish`) for the SipHash state (`traits`); the traits themselves and `DefaultBuildHasher` need rung 3a (entropy source: `$std::random`, not built) |
| std-hash-library#2.2 | `hash_combine`, ordered and unordered | done | over `&[uint64]` instead of iterators |
| std-hash-library#2.3 | stability levels | done | frozen hashers have known answer tests; `FoldHasher` absent (see 3.4) |
| std-hash-library#3 | high speed hashers (heading) | subset | see 3.1 to 3.5 |
| std-hash-library#3.1 | xxHash3 | subset | 64 and 128 bit, seed, secret, derived secret, every length class, scalar path; verified against libxxhash on 0..599 byte inputs. Not built: `hash64_async` (rung 8), `XxHash3Stream` (section 9.1) |
| std-hash-library#3.2 | MurmurHash3 | done | x86_32, x86_128, x64_128, fmix32, fmix64 |
| std-hash-library#3.3 | CityHash | blocked-by-oracle | no CityHash implementation or vector source on this host |
| std-hash-library#3.4 | FNV-1a, wyhash, FoldHasher | subset | FNV-1a 32 and 64 done; wyhash v4.2 is blocked-by-oracle; `FoldHasher` is unspecified beyond its constructors |
| std-hash-library#3.5 | SipHash | done | 1-3 and 2-4, 64 and 128 bit, streaming; verified with OpenSSL |
| std-hash-library#4 | checksums (heading) | done | |
| std-hash-library#4.1 | `Crc32c` | subset | compute, update, combine done in portable table form; `hardware_available` is a constant false (no CPU feature intrinsic at this rung) |
| std-hash-library#4.2 | the CRC catalogue | done | one Rocksoft engine (widths 1..64), ten catalogue entries plus CRC-32/BZIP2 and CRC-32/CKSUM, `CrcCustom` as `hash_crc_new`, `Adler32` with combine, `Crc16Xmodem` as `hash_crc_crc16_hqx`; `table()` accessor is the `table` field of `CrcModel` |
| std-hash-library#5 | consistent hashing | subset | jump hash (exact integer quotient), rendezvous with integer weights, hash ring; `MaglevTable` not built; `RendezvousHasher` weights as `ln` form need floats |
| std-hash-library#6 | probabilistic membership (heading) | subset | |
| std-hash-library#6.1 | Bloom filter | subset | everything except the float constructors `new(n, p)` and `estimated_*` (rung 2f), `insert_batch`/`contains_batch`, `place` (async tier migration) |
| std-hash-library#6.2 | blocked Bloom | not built | integer only, deferred: no obstacle but time |
| std-hash-library#6.3 | counting Bloom | done | 4 bit counters, saturating, `remove` |
| std-hash-library#6.4 | cuckoo filter | not built | integer only, deferred |
| std-hash-library#6.5 | XOR and binary fuse filters | not built | integer only, deferred |
| std-hash-library#7 | cardinality, frequency, similarity (heading) | subset | |
| std-hash-library#7.1 | HyperLogLog++ | blocked-by-rung | the estimator and bias correction need `ln`, `pow` and a bias table (rung 2f); register update and merge are integer and can be added without the estimator |
| std-hash-library#7.2 | Count-Min sketch | subset | add, conservative add, estimate, merge, inner product, saturated cells; float constructor and `decay` need rung 2f; counters are 64 bit only |
| std-hash-library#7.3 | Space-Saving top-k | subset | concrete 64 bit keys; `top` and `merge` done |
| std-hash-library#7.4 | MinHash and SimHash | subset | `jaccard` returned in parts per million (the `f64` form needs rung 2f); feature iterators replaced by slices |
| std-hash-library#8 | Bloom filter lifecycle state machine | blocked-by-rung | `$stmac` is rung 7 |
| std-hash-library#9 | extended reference (heading) | subset | |
| std-hash-library#9.1 | streaming, `Crc64`, file hashing | subset | `Crc64` variants done; `XxHash3Stream` and file hashing not built |
| std-hash-library#9.2 | sizing formulas and edge cases | subset | the edge cases (`k` clamped to 1..32, `m` rounded up to a multiple of 512, error statuses) are built; the formulas that use `ln` are float |
| std-hash-library#9.3 | `HashError` | subset | statuses 1, 2, 3 (see INTERFACES.md); the others belong to structures not built |
| std-hash-library#9.4 | thread safety, hardware notes | informative | |
| std-hash-library#10 | `$export` declarations | blocked-by-rung | export lists are rung 4a; every function of the module is visible to importers |
| std-hash-library#11 | worked examples (heading) | blocked-by-rung | use floats, classes, iterators |
| std-hash-library#11.1 | distinct visitor counting (HLL) | blocked-by-rung | |
| std-hash-library#11.2 | sharded rollups | blocked-by-rung | |
| std-hash-library#11.3 | cache admission with a Bloom filter | blocked-by-rung | `Result`, classes |
| std-hash-library#11.4 | heavy hitters | blocked-by-rung | |
| std-hash-library#12 | parity and migration | informative | |
| std-hash-library#13 | tests and benchmarks | subset | the known answers of the document are checked in `tests/stdlib/core/hash/doc_values`; `$test:` and `$bench:` items need rung 4 |

Beyond the document: SHA-256, SHA-384 and SHA-512 (`digest_sha256`, `digest_sha512`) are promoted for the encoding checksums (Base58Check) and as test oracles; the cryptographic library owns the full digest family.

Doc example census for this document (`doc_examples.sh index`): 29 blocks, 22 gated, 5 module, 1 fragment, 1 decl-only; none is runnable at this rung because every block uses `$class`, `$trait`, `Result[...]`, `$buf[u8]`, `f64` or `$stmac`.
