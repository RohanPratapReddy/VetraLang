# vbf_transport: status

| Item | Status | Notes |
| :--- | :--- | :--- |
| message, modes 0 to 3, chunk chains | done | tests: round trip of `convert_vtra.vbf` in all modes, every bit flip and truncation of sealed and encrypted frames |
| split of modules, stream form, blobs; manifest, frames, want, dedupe store | done | at most 256 frames of at most 262144 bytes; store 128 frames, 256 KiB, no eviction |
| replay and order | done | strictly increasing counter per sender (16 senders); no reorder window |
| verifier gate, identity | done | canonical verifier, strict stream view, blob address |
| work unit messages | done | job, result, error, capability, acknowledgement |
| pipeline entry points, driver | done | `platform/vdk/pipeline/transport.vtra`, `transport_main.vtra`; not in the pipeline facade (needs roots vbf and cr) |
| public key signature trailer | open | the codec seal is HMAC with a shared key |
| socket test with `std/core/os_services` | open | optional; the driver works over pipes |
| several streams at once, flow control, retransmission, frame compression | open | one active stream per receiver |
| known error bands | subset | `vbf_transport_error_registered` knows fixed ranges, not the registry file |
Rigorous fuzzing and throughput measurement are for the final pass.
