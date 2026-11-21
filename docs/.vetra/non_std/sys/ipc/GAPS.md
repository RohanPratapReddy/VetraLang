# sys_ipc: status

Rigorous tests still to write: CRC-32C vectors, header corruption table per validation step, v1.0 and v1.1 round trips, fragment sequences, window accounting, cross implementation frames.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 wire framing | subset | header, extension, CRC-32C, limits; string and header map body encoding, fragments, LZ4 flag handling blocked |
| 3 auth, capability tickets | blocked | needs keys and signatures |
| 4 lanes, broker, routing proxy | blocked | needs sockets and async |
| 5 transports, shared memory rings | blocked | OS features |
| 6 flow control | subset | credit window and deadline check; cancellation, ordering blocked |
| 7 descriptor passing | blocked | OS features |
| 8 state machine | blocked | not built |

Added in `rich.vtra` (`$lang: 9`): `IpcResult`/`IpcOption`, `ipc_decode_r`, `IpcLane` trait with `IpcCountLane` and `ipc_send_frame`, closure hook `ipc_window_take_with`, in order delivery `IpcOrder`, cancel mapping. Still blocked: auth tickets, real transports and shared memory, descriptor passing, header map bodies, LZ4. Stubs removed: 4.
