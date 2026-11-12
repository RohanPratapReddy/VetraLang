# UNIVERSAL MULTI-LANE IPC & WIRE PROTOCOL LIBRARY ($lib::sys::ipc)

- **NOTE**: This specification defines the complete Universal Multi-Lane IPC & Wire Protocol Library (`$lib::sys::ipc`). It provides kernel-level authenticated Unix domain sockets (`SO_PEERCRED`), cross-language lane brokers, binary framing, and capability tickets.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

- **PACKAGE SCOPE**: Non-standard ecosystem library (`$lib::sys::ipc`, package `"lib.sys.ipc"`), installed via `registrar.pkg.yml` and ingested under **`$installed`** scope (`at $env:$path::$installed <- "lib.sys.ipc" get ...`), separate from the compiler-embedded `$default` (`$std::*`) standard libraries.
---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$lib::sys::ipc` coordinates zero-copy cross-process and cross-language communication:

| Sub-Namespace | Core Responsibilities | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$lib::sys::ipc::lanes`** | Multi-lane architecture (Daemon, Backend, Worker, and Broker lanes) | `$vmem.$tier2_dram` |
| **`$lib::sys::ipc::wire`** | Binary frame encoding/decoding, CRC32-C verification, framing protocols | `$vmem.$tier1_sram` / `$vmem.$tier0_cache` |
| **`$lib::sys::ipc::auth`** | Kernel peer credential checks (`SO_PEERCRED`), capability tickets | Host Kernel Sockets |
| **`$lib::sys::ipc::proxy`** | Local loopback and UDS routing proxies with backpressure management | `$vmem.$tier2_dram` |

---

# 2. WIRE FRAMING & CODEC ($lib::sys::ipc::wire)

All messages exchanged across IPC channels use invariant binary framing:

```vetra
$struct: FrameHeader {
    u16 magic_bytes;            # 0x5349 ("SI" for System IPC)
    u16 protocol_version;       # 0x0100 (v1.0)
    u32 payload_length;
    u32 sequence_number;
    u32 crc32c_checksum;
}

$struct: ControlRequest {
    string operation;
    string target_group;
    $dict<string, string>: headers;
    $buf[u8]: payload;
}

$struct: ControlResponse {
    i32 status_code;
    string status_message;
    $buf[u8]: payload;
}

$class: "WireCodec" {
    $fn:"encode_frame"(ControlRequest request, &mut $buf[u8] out_buffer) -> u64;
    $fn:"decode_frame"(&$buf[u8] in_buffer) -> Result<ControlRequest, string>;
    $fn:"encode_response"(ControlResponse response, &mut $buf[u8] out_buffer) -> u64;
    $fn:"decode_response"(&$buf[u8] in_buffer) -> Result<ControlResponse, string>;
}
```

---

# 3. KERNEL AUTHENTICATION & CAPABILITY TICKETS ($lib::sys::ipc::auth)

Guarantees mutual process authentication and scoped operational grants:

```vetra
$struct: PeerCredentials {
    u32 pid;
    u32 uid;
    u32 gid;
}

$struct: CapabilityTicket {
    string ticket_id;
    string granted_to_instance;
    $list<string>: permitted_operations;
    u64 expires_at_timestamp;
    $arr[u8, 64]: cryptographic_signature;
}

$class: "PeerCredentialValidator" {
    $fn:"get_peer_credentials"(i32 socket_fd) -> Result<PeerCredentials, string>;
    $fn:"verify_ticket"(CapabilityTicket ticket, string requested_op) -> bool;
}
```

---

# 4. MULTI-LANE IPC BROKER & ROUTING PROXY ($lib::sys::ipc::lanes & $lib::sys::ipc::proxy)

```vetra
$class: "MultiLaneIpcBroker" {
    $field: string socket_directory;

    $fn:"new"(string socket_directory) -> MultiLaneIpcBroker;
    $fn:"bind_lane"(string lane_name) -> Result<void, string>;
    $fn:"send_request"(string target_lane, ControlRequest request) -> Result<ControlResponse, string>;
    $fn:"register_handler"(string operation, fn(ControlRequest) -> ControlResponse handler) -> void;
}

$struct: IpcProxyRoute {
    string ingress_uds_path;
    string target_loopback_addr;
    u32 max_inflight_frames;
    u32 high_watermark_bytes;
}

$class: "IpcRoutingProxy" {
    $field: $list<IpcProxyRoute>: routes;

    $fn:"new"() -> IpcRoutingProxy;
    $fn:"add_route"(IpcProxyRoute route) -> Result<void, string>;
    $fn:"forward_with_backpressure"(ControlRequest req) -> Result<ControlResponse, string>;
}
```

---

# 5. FORMAL STATE MACHINE: IPC FRAME EXCHANGE ($stmac)

The lifecycle of an authenticated message exchange across IPC sockets is modeled by **`ipc_frame_exchange_fsm`**.
- **Strict Invariant**: In all state machine models, **every individual state MUST strictly be defined as an individual `$struct`**.

```vetra
# Definition of individual state structs
$struct: $state_ipc_idle {
    $id: 0;
    $name: "IPC_IDLE";
    $desc: "Channel open; waiting for incoming frame transmission";
}

$struct: $state_ipc_framing {
    $id: 1;
    $name: "IPC_FRAMING";
    $desc: "Reading binary frame header; verifying CRC32-C checksum";
}

$struct: $state_ipc_peercred_authenticating {
    $id: 2;
    $name: "PEERCRED_AUTHENTICATING";
    $desc: "Validating OS kernel socket credentials and capability ticket";
}

$struct: $state_ipc_dispatching {
    $id: 3;
    $name: "DISPATCHING_OPERATION";
    $desc: "Routing control request to target lane handler; executing operation";
}

$struct: $state_ipc_fault {
    $id: 4;
    $name: "IPC_FAULT";
    $desc: "Corrupted frame, checksum mismatch, or unauthorized access";
}

$struct: $state_ipc_backpressure_throttled {
    $id: 5;
    $name: "BACKPRESSURE_THROTTLED";
    $desc: "Target lane ring buffer full; proxy holding ingress frames";
}

# State machine declaration
$stmac: ($name <- "ipc_frame_exchange_fsm"; $model <- "multi-lane-ipc") {
    $current_state: &$state_ipc_idle;

    $transition: ($from <- &$state_ipc_idle, $to <- &$state_ipc_framing, $guard <- (bytes_available == true)) {
        $current_state <- &$state_ipc_framing;
    }

    $transition: ($from <- &$state_ipc_framing, $to <- &$state_ipc_peercred_authenticating, $guard <- (checksum_valid == true)) {
        $current_state <- &$state_ipc_peercred_authenticating;
    }

    $transition: ($from <- &$state_ipc_framing, $to <- &$state_ipc_fault, $guard <- (checksum_invalid == true)) {
        $current_state <- &$state_ipc_fault;
    }

    $transition: ($from <- &$state_ipc_peercred_authenticating, $to <- &$state_ipc_dispatching, $guard <- (auth_passed == true)) {
        $current_state <- &$state_ipc_dispatching;
    }

    $transition: ($from <- &$state_ipc_peercred_authenticating, $to <- &$state_ipc_fault, $guard <- (auth_failed == true)) {
        $current_state <- &$state_ipc_fault;
    }

    $transition: ($from <- &$state_ipc_dispatching, $to <- &$state_ipc_backpressure_throttled, $guard <- (lane_saturated == true)) {
        $current_state <- &$state_ipc_backpressure_throttled;
    }

    $transition: ($from <- &$state_ipc_backpressure_throttled, $to <- &$state_ipc_dispatching, $guard <- (lane_drained == true)) {
        $current_state <- &$state_ipc_dispatching;
    }

    $transition: ($from <- &$state_ipc_dispatching, $to <- &$state_ipc_idle, $guard <- (response_sent == true)) {
        $current_state <- &$state_ipc_idle;
    }
}
```

---

# 6. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy:

```vetra
$export: {
    $obj: {
        WireCodec,
        PeerCredentialValidator,
        MultiLaneIpcBroker,
        IpcRoutingProxy
    };
    $struct: {
        FrameHeader,
        ControlRequest,
        ControlResponse,
        PeerCredentials,
        CapabilityTicket,
        IpcProxyRoute,
        $state_ipc_idle,
        $state_ipc_framing,
        $state_ipc_peercred_authenticating,
        $state_ipc_dispatching,
        $state_ipc_fault,
        $state_ipc_backpressure_throttled
    };
    $stmac: {
        ipc_frame_exchange_fsm
    }
}
```

---

# 7. PRACTICAL INGESTION & USAGE EXAMPLES

## 1. Zero-Copy Local IPC Request
```vetra
at $env:$path::$installed <- "lib.sys.ipc" get { "MultiLaneIpcBroker", "ControlRequest", "ControlResponse" }

$fn:"invoke_worker_task"() -> void {
    $var: MultiLaneIpcBroker broker <- MultiLaneIpcBroker.new("/run/system/hub");

    $var: ControlRequest req <- ControlRequest(
        operation: "task.execute",
        target_group: "workers",
        headers: { "Priority": "High" },
        payload: $buf[u8].new(0)
    );

    $var: Result<ControlResponse, string> res <- broker.send_request("workers", req);
    $match (res) {
        Ok(reply) -> $std::io::println("Worker response: {reply.status_code}"),
        Err(err)   -> $std::io::println("IPC error: {err}")
    }
}
```
