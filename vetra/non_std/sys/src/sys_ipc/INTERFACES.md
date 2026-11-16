# sys_ipc: interfaces

Facade `../sys_ipc.vtra`, parts `errors`, `wire`. Import `$import: $ns::sys_ipc;` (compile with `--root ns=<vetra>/non_std/sys/src --root sc=<vetra>/std/core/src`). Status is `int64`: 0 success, else the SysIpcError number (10720 .. 10739). Frames are byte buffers; `ipc_frame_decode` locates the payload by `IpcFrame.payload_off` and `length`.

| Document spelling | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, SysIpcError]` | status `int64` plus out arguments | payload enums and generics |
| `WireCodec` class, `ControlRequest` | frame level functions over payload bytes | classes, dictionaries |
| `FrameType` enum | `IPC_REQUEST` .. `IPC_GOAWAY` constants | enums |

Functions: `ipc_frame_encode/peek/decode`, `ipc_window_grant/take`, `ipc_deadline_check`.

Part `rich`/`swim` (language level 9): generic Option and Result enums, traits and closures; importers compile at `--lang 9` (`$lang: 9;` in the unit).
