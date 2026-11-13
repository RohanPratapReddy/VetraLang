# STANDARD NETWORK INFRASTRUCTURE AUTOMATION & SSH2/NETCONF LIBRARY ($std::net::automation, $std::ssh, $std::netmiko, $std::napalm, $std::nornir, $std::netconf)

- **NOTE**: This specification defines **`$std::net::automation`**, **`$std::ssh`** (full Python `paramiko` SSH2/SFTP parity), **`$std::netmiko`** (multi-vendor CLI automation over SSH/Serial), **`$std::napalm`** (unified multi-vendor configuration transaction & getter API), **`$std::nornir`** (threaded inventory runner), **`$std::netconf`** (`ncclient` RPCs), and **`TextFsmTemplate`/`ScrapliDriver`/`IpNetwork`**, registered natively in **`$default`** (spec `#112`).
- **NOTE**: Reuses cryptographic primitives from [`$std::crypto`](../crypto/std-crypto-library.md), raw sockets from [`$std::net`](std-net-library.md), SSH/device exception types (`E7216`–`E7220`) from [`$std::errors`](../core/std-errors-and-exceptions-library.md), and the multiplexed reactor / `$tier1_secure_sram` SSH key handling from [`network-engine.md`](../../engines/network-engine.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$const_time`, `$secure_zero`, `$self_ref`). Traditional dunder syntax is strictly forbidden.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

- **NOTE (round 2)**: execution classes and awaited-form signatures are defined at the head of section 4B (gap `R2-F4-02`); owned trait objects are written `$own dyn Trait` (gap `R2-F4-01`; no `Box<dyn>`); receiver notation follows the dominant form (`R2-A5-02`). Errors: the legacy protocol structs `SSHException`..`NetconfRpcError` (`E7216`-`E7220`) plus the typed enum `NetAutoError` (section 7.1).

> **PENDING CONVENTION (R2-F4-01)**: owned trait-object notation (`$own dyn Trait`) replaces Rust's `Box<dyn Trait>`; conventions define `dyn Trait` but no owning spelling.

> **PENDING CONVENTION (R2-F4-02)**: awaited-form signatures for I/O methods of non-`Async*` classes (see section 4B header).

## Table of contents

1. Sub-module architecture; 2. paramiko SSH2/SFTP; 3. Netmiko and NAPALM; 4. Nornir, NETCONF, Scrapli, TextFSM, IP addressing; 4B. SSH2 protocol depth (algorithm policy, auth methods, certificates, forwarding, SFTP extensions); 4C. Netmiko/Scrapli/NAPALM/NETCONF/Nornir/TextFSM/ipaddress depth; 5. device-transaction FSM and `$export`; 6. worked example; 7. extended reference (7.1 `NetAutoError`, 7.2 security, 7.3 ownership, 7.4 edge cases, 7.5 platform, 7.6 migration, 7.7 tests, 7.8 links)

---

# 1. SUB-MODULE ARCHITECTURE

| Sub-Namespace | Python Equivalent | Primary Responsibilities | Memory Tier Binding |
| :--- | :--- | :--- | :--- |
| **`$std::ssh`** | `paramiko` | `SSHClient`, `AutoAddPolicy`/`RejectPolicy`/`WarningPolicy`, `RSAKey`/`Ed25519Key`/`ECDSAKey`, `SSHTransport`, `SSHChannel`, `SFTPClient`, `SSHAgent`, `ProxyCommand`, `SSHConfig` | `$vmem.$tier2_dram` / `$tier1_secure_sram` |
| **`$std::netmiko`** | `netmiko` | `ConnectHandler`, `BaseConnection`, `DevicePlatform` (Cisco IOS/XE/NX-OS/XR, Juniper, Arista), `SSHDetect`, `NetmikoFileTransfer`, `send_command`, `send_config_set`, TextFSM/Genie | `$vmem.$tier2_dram` |
| **`$std::napalm`** | `napalm` | `NetworkDriver`, `get_network_driver`, `get_facts`/`interfaces`/`bgp`/`lldp`/`arp`/`route_to`, `load_merge_candidate`, `load_replace_candidate`, `compare_config`, `commit_config`, `rollback` | `$vmem.$tier2_dram` |
| **`$std::nornir` / `$std::netconf`** | `nornir`, `ncclient`, `scrapli`, `textfsm`, `ipaddress` | `InitNornir`, `Inventory`, `AggregatedResult`, `NcclientManager` (`get_config`/`edit_config`/`validate`/`commit`), `ScrapliDriver`, `TextFsmTemplate`, `IpNetwork` | `$vmem.$tier2_dram` / `$routine` |

---

# 2. PYTHON `paramiko` SSH2 & SFTP PARITY (`$std::ssh`)

```vetra
$trait: MissingHostKeyPolicy {
    $fn:"missing_host_key"(&self, &SSHClient client, str hostname, &ParamikoPKey key) -> Result[void, SSHException];
}

$cls: "AutoAddPolicy"  $impl MissingHostKeyPolicy { $static $method: "new"() -> AutoAddPolicy;  $mtd:"missing_host_key"(&self, &SSHClient c, str h, &ParamikoPKey k) -> Result[void, SSHException]; }
$cls: "RejectPolicy"   $impl MissingHostKeyPolicy { $static $method: "new"() -> RejectPolicy;   $mtd:"missing_host_key"(&self, &SSHClient c, str h, &ParamikoPKey k) -> Result[void, SSHException]; }
$cls: "WarningPolicy"  $impl MissingHostKeyPolicy { $static $method: "new"() -> WarningPolicy;  $mtd:"missing_host_key"(&self, &SSHClient c, str h, &ParamikoPKey k) -> Result[void, SSHException]; }

$trait: ParamikoPKey {
    $fn:"get_name"(&self) -> str;
    $fn:"get_bits"(&self) -> u32;
    $fn:"get_fingerprint"(&self) -> $buf[u8];
    $fn:"sign_ssh_data"[$const_time](&self, &$buf[u8] data) -> $buf[u8];
    $fn:"verify_ssh_sig"(&self, &$buf[u8] data, &$buf[u8] msg) -> bool;
}

$cls: "RSAKey"     $impl ParamikoPKey { $static $method: "from_private_key_file"(str filename, Option[str] password <- None) -> Result[RSAKey, SSHException]; $static $method: "generate"(u32 bits <- 4096u32) -> RSAKey; $mtd:"get_name"() -> str; $mtd:"get_bits"() -> u32; $mtd:"get_fingerprint"() -> $buf[u8]; $mtd:"sign_ssh_data"(&$buf[u8] d) -> $buf[u8]; $mtd:"verify_ssh_sig"(&$buf[u8] d, &$buf[u8] m) -> bool; }
$cls: "Ed25519Key" $impl ParamikoPKey { $static $method: "from_private_key_file"(str filename, Option[str] password <- None) -> Result[Ed25519Key, SSHException]; $mtd:"get_name"() -> str; $mtd:"get_bits"() -> u32; $mtd:"get_fingerprint"() -> $buf[u8]; $mtd:"sign_ssh_data"(&$buf[u8] d) -> $buf[u8]; $mtd:"verify_ssh_sig"(&$buf[u8] d, &$buf[u8] m) -> bool; }
$cls: "ECDSAKey"   $impl ParamikoPKey { $static $method: "from_private_key_file"(str filename, Option[str] password <- None) -> Result[ECDSAKey, SSHException]; $mtd:"get_name"() -> str; $mtd:"get_bits"() -> u32; $mtd:"get_fingerprint"() -> $buf[u8]; $mtd:"sign_ssh_data"(&$buf[u8] d) -> $buf[u8]; $mtd:"verify_ssh_sig"(&$buf[u8] d, &$buf[u8] m) -> bool; }
$cls: "DSSKey"     $impl ParamikoPKey { $static $method: "from_private_key_file"(str filename, Option[str] password <- None) -> Result[DSSKey, SSHException]; $mtd:"get_name"() -> str; $mtd:"get_bits"() -> u32; $mtd:"get_fingerprint"() -> $buf[u8]; $mtd:"sign_ssh_data"(&$buf[u8] d) -> $buf[u8]; $mtd:"verify_ssh_sig"(&$buf[u8] d, &$buf[u8] m) -> bool; }

$cls: "SSHAgent"     { $static $method: "new"() -> SSHAgent; $mtd:"get_keys"($self_ref) -> $list[$own dyn ParamikoPKey]; $mtd:"close"(&mut self) -> void; }
$cls: "HostKeys"     { $static $method: "new"(Option[str] filename <- None) -> HostKeys; $mtd:"load"(&mut self, str filename) -> Result[void, SSHException]; $mtd:"add"(&mut self, str hostname, str keytype, &dyn ParamikoPKey key) -> void; }
$cls: "SSHConfig"    { $static $method: "from_path"(str path) -> Result[SSHConfig, SSHException]; $mtd:"lookup"($self_ref, str hostname) -> $dict[str, Any]; }
$cls: "ProxyCommand" { $static $method: "new"(str command_line) -> ProxyCommand; $mtd:"send"(&mut self, &$buf[u8] content) -> usize; $mtd:"recv"(&mut self, usize size) -> $buf[u8]; $mtd:"close"(&mut self) -> void; }

$cls: "ChannelFile" {
    $mtd:"read"(&mut self, Option[usize] size <- None) -> $buf[u8];
    $mtd:"readline"(&mut self) -> str;
    $mtd:"write"(&mut self, &$buf[u8] data) -> usize;
    $mtd:"close"(&mut self) -> void;
}

$cls: "SSHChannel" {
    $mtd:"exec_command"(&mut self, str command) -> Result[void, SSHException];
    $mtd:"invoke_shell"(&mut self) -> Result[void, SSHException];
    $mtd:"get_pty"(&mut self, str term <- "vt100", u32 width <- 80u32, u32 height <- 24u32) -> Result[void, SSHException];
    $mtd:"recv_ready"($self_ref) -> bool;
    $mtd:"send_ready"($self_ref) -> bool;
    $mtd:"recv"(&mut self, usize nbytes) -> Result[$buf[u8], SSHException];
    $mtd:"send"(&mut self, &$buf[u8] s) -> Result[usize, SSHException];
    $mtd:"sendall"(&mut self, &$buf[u8] s) -> Result[void, SSHException];
    $mtd:"recv_exit_status"(&mut self) -> i32;
    $mtd:"settimeout"(&mut self, Option[f64] value) -> void;
    $mtd:"close"(&mut self) -> void;
}

$cls: "SSHTransport" {
    $static $method: "new"(TcpStream sock) -> Result[SSHTransport, SSHException];
    $mtd:"start_client"(&mut self) -> Result[void, SSHException];
    $mtd:"auth_publickey"(&mut self, str username, &dyn ParamikoPKey key) -> Result[void, AuthenticationException];
    $mtd:"auth_password"[$const_time](&mut self, str username, str password) -> Result[void, AuthenticationException];
    $mtd:"open_session"(&mut self) -> Result[SSHChannel, SSHException];
    $mtd:"open_channel"(&mut self, str kind, Option[SocketAddr] dest_addr <- None, Option[SocketAddr] src_addr <- None) -> Result[SSHChannel, SSHException];
    $mtd:"set_keepalive"(&mut self, u32 interval_secs) -> void;
    $mtd:"close"(&mut self) -> void;
}

$struct: SFTPAttributes { u64 st_size; u32 st_uid; u32 st_gid; u32 st_mode; i64 st_atime; i64 st_mtime; Option[str] filename; }
$cls: "SFTPFile" { $mtd:"read"(&mut self, Option[usize] size <- None) -> $buf[u8]; $mtd:"write"(&mut self, &$buf[u8] data) -> void; $mtd:"close"(&mut self) -> void; }

$cls: "SFTPClient" {
    $static $method: "from_transport"(&mut SSHTransport t) -> Result[SFTPClient, SSHException];
    $mtd:"get"(&mut self, str remotepath, str localpath) -> Result[void, SSHException];
    $mtd:"put"(&mut self, str localpath, str remotepath) -> Result[SFTPAttributes, SSHException];
    $mtd:"open"(&mut self, str filename, str mode <- "r") -> Result[SFTPFile, SSHException];
    $mtd:"listdir_attr"($self_ref, str path <- ".") -> Result[$list[SFTPAttributes], SSHException];
    $mtd:"stat"($self_ref, str path) -> Result[SFTPAttributes, SSHException];
    $mtd:"mkdir"(&mut self, str path, u32 mode <- 511u32) -> Result[void, SSHException];
    $mtd:"remove"(&mut self, str path) -> Result[void, SSHException];
    $mtd:"close"(&mut self) -> void;
}

$cls: "SSHClient" {
    $static $method: "new"() -> SSHClient;
    $mtd:"set_missing_host_key_policy"(&mut self, $own dyn MissingHostKeyPolicy policy) -> void;
    $mtd:"load_system_host_keys"(&mut self, Option[str] filename <- None) -> void;
    $mtd:"connect"(&mut self, str hostname, u16 port <- 22u16, Option[str] username <- None, Option[str] password <- None, Option[$own dyn ParamikoPKey] pkey <- None, Option[str] key_filename <- None, Option[f64] timeout <- None, Option[ProxyCommand] sock <- None) -> Result[void, AuthenticationException];
    $mtd:"exec_command"(&mut self, str command, Option[f64] timeout <- None, bool get_pty <- false) -> Result[(ChannelFile, ChannelFile, ChannelFile), SSHException];
    $mtd:"invoke_shell"(&mut self, str term <- "vt100", u32 width <- 80u32, u32 height <- 24u32) -> Result[SSHChannel, SSHException];
    $mtd:"open_sftp"(&mut self) -> Result[SFTPClient, SSHException];
    $mtd:"get_transport"($self_ref) -> Option[&SSHTransport];
    $mtd:"close"(&mut self) -> void;
}
```

---

# 3. NETMIKO & NAPALM MULTI-VENDOR DEVICE AUTOMATION (`$std::netmiko`, `$std::napalm`)

```vetra
# ==========================================
# A. Netmiko Multi-Vendor SSH Device Driver
# ==========================================
$enum: DevicePlatform {
    cisco_ios, cisco_xe, cisco_nxos, cisco_xr, cisco_asa,
    juniper_junos, arista_eos, paloalto_panos, fortinet, huawei, linux, autodetect
}

$cls: "BaseConnection" {
    $field: str host;
    $field: DevicePlatform device_type;
    $field: u16 port;
    $mtd:"find_prompt"(&mut self) -> Result[str, NetmikoTimeoutException];
    $mtd:"enable"(&mut self, str cmd <- "enable", str pattern <- "ssword") -> Result[void, NetmikoTimeoutException];
    $mtd:"exit_enable_mode"(&mut self) -> void;
    $mtd:"check_config_mode"($self_ref) -> bool;
    $mtd:"config_mode"(&mut self) -> Result[str, NetmikoTimeoutException];
    $mtd:"exit_config_mode"(&mut self) -> void;
    $mtd:"send_command"(&mut self, str command_string, Option[str] expect_string <- None, f64 read_timeout <- 10.0, bool use_textfsm <- false, bool use_genie <- false, bool use_ttp <- false) -> Result[Any, NetmikoTimeoutException];
    $mtd:"send_command_timing"(&mut self, str command_string, f64 delay_factor <- 1.0, f64 read_timeout <- 10.0) -> Result[str, NetmikoTimeoutException];
    $mtd:"send_multiline"(&mut self, &$list[(str, str)] commands) -> Result[str, NetmikoTimeoutException];
    $mtd:"send_config_set"(&mut self, &$list[str] config_commands, bool exit_config_mode <- true, bool enter_config_mode <- true) -> Result[str, NetmikoTimeoutException];
    $mtd:"send_config_from_file"(&mut self, str config_file) -> Result[str, NetmikoTimeoutException];
    $mtd:"commit"(&mut self, bool confirm <- false, Option[u32] confirm_delay <- None, str comment <- "") -> Result[str, NetmikoTimeoutException];
    $mtd:"save_config"(&mut self, str cmd <- "write mem") -> Result[str, NetmikoTimeoutException];
    $mtd:"disconnect"(&mut self) -> void;
}

$cls: "ConnectHandler" {
    $static $method: "connect"(DevicePlatform device_type, str host, str username, Option[str] password <- None, Option[str] secret <- None, u16 port <- 22u16, bool use_keys <- false, Option[str] key_file <- None, f64 timeout <- 100.0) -> Result[BaseConnection, NetmikoTimeoutException];
}

$cls: "SSHDetect" {
    $static $method: "new"(str host, str username, str password) -> Result[SSHDetect, NetmikoTimeoutException];
    $mtd:"autodetect"(&mut self) -> Option[DevicePlatform];
}

$cls: "NetmikoFileTransfer" {
    $static $method: "file_transfer"(&mut BaseConnection ssh_conn, str source_file, str dest_file, str direction <- "put", bool verify_file <- true, bool overwrite_file <- false) -> Result[$dict[str, bool], SSHException];
}

$fn:"netmiko_redispatch"(&mut BaseConnection connection, DevicePlatform device_type, bool session_prep <- true) -> Result[void, NetmikoTimeoutException];

# ==========================================
# B. NAPALM Unified Network Device Abstraction & Transactional Config
# ==========================================
$struct: NapalmFacts { str hostname; str vendor; str model; str os_version; str serial_number; str fqdn; f64 uptime; $list[str] interface_list; }

$trait: NetworkDriver {
    $fn:"open"(&mut self) -> Result[void, SSHException];
    $fn:"close"(&mut self) -> void;
    $fn:"is_alive"($self_ref) -> bool;
    $fn:"get_facts"($self_ref) -> Result[NapalmFacts, SSHException];
    $fn:"get_interfaces"($self_ref) -> Result[$dict[str, Any], SSHException];
    $fn:"get_interfaces_ip"($self_ref) -> Result[$dict[str, Any], SSHException];
    $fn:"get_interfaces_counters"($self_ref) -> Result[$dict[str, Any], SSHException];
    $fn:"get_lldp_neighbors"($self_ref) -> Result[$dict[str, Any], SSHException];
    $fn:"get_lldp_neighbors_detail"($self_ref) -> Result[$dict[str, Any], SSHException];
    $fn:"get_bgp_neighbors"($self_ref) -> Result[$dict[str, Any], SSHException];
    $fn:"get_bgp_neighbors_detail"($self_ref) -> Result[$dict[str, Any], SSHException];
    $fn:"get_arp_table"($self_ref) -> Result[$list[$dict[str, Any]], SSHException];
    $fn:"get_mac_address_table"($self_ref) -> Result[$list[$dict[str, Any]], SSHException];
    $fn:"get_route_to"($self_ref, str destination <- "", str protocol <- "") -> Result[$dict[str, Any], SSHException];
    $fn:"get_environment"($self_ref) -> Result[$dict[str, Any], SSHException];
    $fn:"get_optics"($self_ref) -> Result[$dict[str, Any], SSHException];
    $fn:"get_vlans"($self_ref) -> Result[$dict[str, Any], SSHException];
    $fn:"get_users"($self_ref) -> Result[$dict[str, Any], SSHException];
    $fn:"get_config"($self_ref, str retrieve <- "all", bool sanitized <- false) -> Result[$dict[str, str], SSHException];
    $fn:"ping"($self_ref, str destination, u32 count <- 5u32) -> Result[$dict[str, Any], SSHException];
    $fn:"traceroute"($self_ref, str destination) -> Result[$dict[str, Any], SSHException];
    $fn:"load_merge_candidate"(&mut self, Option[str] filename <- None, Option[str] config <- None) -> Result[void, NapalmMergeConfigException];
    $fn:"load_replace_candidate"(&mut self, Option[str] filename <- None, Option[str] config <- None) -> Result[void, NapalmMergeConfigException];
    $fn:"compare_config"($self_ref) -> str;
    $fn:"commit_config"(&mut self, str message <- "", bool revert_in_secs <- false) -> Result[void, NapalmMergeConfigException];
    $fn:"discard_config"(&mut self) -> void;
    $fn:"rollback"(&mut self) -> Result[void, NapalmMergeConfigException];
    $fn:"confirm_commit"(&mut self) -> Result[void, NapalmMergeConfigException];
    $fn:"has_pending_commit"($self_ref) -> bool;
    $fn:"compliance_report"($self_ref, str validation_file) -> Result[$dict[str, Any], SSHException];
}

$cls: "IOSDriver"   $impl NetworkDriver { $static $method: "new"(str hostname, str username, str password, u32 timeout <- 60u32) -> IOSDriver; }
$cls: "EOSDriver"   $impl NetworkDriver { $static $method: "new"(str hostname, str username, str password, u32 timeout <- 60u32) -> EOSDriver; }
$cls: "NXOSDriver"  $impl NetworkDriver { $static $method: "new"(str hostname, str username, str password, u32 timeout <- 60u32) -> NXOSDriver; }
$cls: "JunosDriver" $impl NetworkDriver { $static $method: "new"(str hostname, str username, str password, u32 timeout <- 60u32) -> JunosDriver; }
$cls: "IOSXRDriver" $impl NetworkDriver { $static $method: "new"(str hostname, str username, str password, u32 timeout <- 60u32) -> IOSXRDriver; }

$fn:"get_network_driver"(str name) -> Result[$own dyn NetworkDriver, SSHException];
```

---

# 4. NORNIR, NETCONF (`ncclient`), SCRAPLI, TEXTFSM & IP ADDRESSING

```vetra
$cls: "IpNetwork" {
    $static $method: "parse"(str cidr) -> Result[IpNetwork, NetAutoError];
    $mtd:"hosts"($self_ref) -> $list[str];
    $mtd:"subnets"($self_ref, u8 new_prefix) -> $list[IpNetwork];
    $mtd:"overlaps"($self_ref, &IpNetwork other) -> bool;
}

$cls: "TextFsmTemplate" {
    $static $method: "from_file"(str template_path) -> Result[TextFsmTemplate, TextFsmError];
    $mtd:"parse_text"($self_ref, str raw_cli_output) -> $list[$dict[str, str]];   # list-valued fields: see parse_text_to_dicts
}

$cls: "NcclientManager" {
    $static $method: "connect"(str host, u16 port <- 830u16, str username <- "", str password <- "", bool hostkey_verify <- true) -> Result[NcclientManager, NetconfRpcError];
    $mtd:"get_config"(&mut self, str source <- "running") -> Result[str, NetconfRpcError];
    $mtd:"edit_config"(&mut self, str target, str config_xml) -> Result[str, NetconfRpcError];
    $mtd:"validate"(&mut self, str source <- "candidate") -> Result[str, NetconfRpcError];
    $mtd:"commit"(&mut self, bool confirmed <- false, u32 timeout <- 600u32) -> Result[str, NetconfRpcError];
    $mtd:"lock"(&mut self, str target <- "candidate") -> Result[void, NetconfRpcError];
    $mtd:"unlock"(&mut self, str target <- "candidate") -> Result[void, NetconfRpcError];
    $mtd:"close_session"(&mut self) -> void;
}

$cls: "ScrapliDriver" {
    $static $method: "new"(str host, str auth_username, str auth_password, str platform) -> ScrapliDriver;
    $mtd:"open"(&mut self) -> Result[void, SSHException];
    $mtd:"send_command"(&mut self, str command) -> Result[str, NetmikoTimeoutException];
    $mtd:"send_configs"(&mut self, &$list[str] configs) -> Result[str, NetmikoTimeoutException];
    $mtd:"close"(&mut self) -> void;
}

$cls: "NornirHost"       { $field: str name; $field: str hostname; $field: str platform; $field: $dict[str, Any] data; }
$cls: "NornirInventory"  { $field: $dict[str, NornirHost] hosts; $mtd:"filter"($self_ref, &$dict[str, Any] criteria) -> NornirInventory; }
$cls: "NornirResult"     { $field: NornirHost host; $field: Any result; $field: bool failed; $field: bool changed; }
$cls: "AggregatedResult" { $field: $dict[str, NornirResult] results; $mtd:"failed_hosts"($self_ref) -> $dict[str, NornirResult]; }
$cls: "NornirRunner"     {
    $static $method: "init"(str config_file <- "config.yaml", u32 num_workers <- 20u32) -> Result[NornirRunner, SSHException];
    $mtd:"run"(&mut self, fn(&NornirHost) -> NornirResult task) -> AggregatedResult;
}
```

---

# 4B. SSH2 PROTOCOL DEPTH: ALGORITHM POLICY, AUTHENTICATION METHODS, CERTIFICATES, FORWARDING & SFTP EXTENSIONS (`$std::ssh`)

Execution classes for sections 2-4C: every operation that touches a socket, pipe, serial line, SFTP handle or NETCONF session is **ASYNC** (`$handle[Result[T, E]]`, completion via `$intr_cycle` of the network reactor); the non-`Async*` class bodies of this file are written in **awaited form** (gap `R2-F4-02`: a `conn.send_command(...)` in a `$async $fn` is `conn.send_command(...).await?`; the routine parks, the OS thread does not). **COMPUTE**: key parsing and fingerprinting, `sign_ssh_data`/`verify_ssh_sig` (constant-time, `$const_time`), `TextFsmTemplate.parse_text`, `IpNetwork.*`, `SSHConfig.lookup`, `NapalmFacts` normalisation, inventory filtering. **SYNC-GATE**: only the constant-time zeroization of password/key buffers (`$secure_zero`) after authentication and on `$drop`.

```vetra
# ---------- algorithm policy (RFC 4253 section 7, RFC 8308 ext-info, OpenSSH extensions) ----------
$struct: SshAlgorithmPolicy {
    $list[str] kex;                 # default: "curve25519-sha256", "sntrup761x25519-sha512@openssh.com", "ecdh-sha2-nistp256", "ecdh-sha2-nistp384", "ecdh-sha2-nistp521", "diffie-hellman-group-exchange-sha256", "diffie-hellman-group16-sha512", "diffie-hellman-group14-sha256"
    $list[str] host_key;            # default: "ssh-ed25519", "ecdsa-sha2-nistp256/384/521", "rsa-sha2-512", "rsa-sha2-256", "sk-ssh-ed25519@openssh.com", "ssh-ed25519-cert-v01@openssh.com"
    $list[str] ciphers;             # default: "chacha20-poly1305@openssh.com", "aes256-gcm@openssh.com", "aes128-gcm@openssh.com", "aes256-ctr", "aes192-ctr", "aes128-ctr"
    $list[str] macs;                # default (only for non-AEAD ciphers): "hmac-sha2-512-etm@openssh.com", "hmac-sha2-256-etm@openssh.com"
    $list[str] compression;         # default ["none", "zlib@openssh.com"]
    bool strict_kex;                # default true: "kex-strict-c-v00@openssh.com" (Terrapin mitigation: sequence-number reset on NEWKEYS, no unexpected messages during KEX)
    bool allow_legacy;              # default false: enables diffie-hellman-group1-sha1, group14-sha1, ssh-rsa (SHA-1), ssh-dss, 3des-cbc, aes*-cbc, hmac-sha1, hmac-md5 for old network gear
    u32  rekey_bytes;               # default 1 GiB for AEAD/CTR (RFC 4253 section 9 suggests 1 GB), 64 MiB for 64-bit-block ciphers
    f64  rekey_seconds;             # default 3600.0
    u32  min_rsa_bits;              # default 2048 (3072 for FIPS profile)
}
$fn:"ssh_fips_policy"() -> SshAlgorithmPolicy;       # aes-gcm/ctr + hmac-sha2 + ecdh/rsa-sha2 only, RSA >= 3072; no chacha20, no ed25519 unless allowed by the active FIPS module profile

$struct: SshConnectOptions {
    str hostname;  u16 port;  Option[str] username;
    Option[str] password;  Option[$own dyn ParamikoPKey] pkey;  Option[str] key_filename;  Option[str] passphrase;
    bool allow_agent;               # default true: use SSH_AUTH_SOCK / Pageant / Windows OpenSSH pipe
    bool look_for_keys;             # default true: ~/.ssh/id_ed25519, id_ecdsa, id_rsa (never id_dsa unless allow_legacy)
    bool gss_auth;                  # Kerberos GSSAPI (RFC 4462) incl. delegation flag below
    bool gss_deleg_creds;
    Option[f64] timeout;            # TCP connect
    Option[f64] banner_timeout;     # default 15.0
    Option[f64] auth_timeout;       # default 30.0
    Option[f64] channel_timeout;    # default 100.0 for open_session
    Option[ProxyCommand] sock;      # ProxyCommand / ProxyJump socket
    Option[$list[SshJumpHost]] proxy_jump;
    SshAlgorithmPolicy algorithms;
    Option[$list[str]] disabled_algorithms;     # paramiko-compatible per-category switch-off
    u32 keepalive_interval_s;       # 0 = off
    u32 keepalive_count_max;        # default 3: connection declared dead after 3 unanswered global requests
    bool compress;
    Option[str] known_hosts_file;
    SshHostKeyPolicyKind host_key_policy;       # default Reject
}
$enum: SshHostKeyPolicyKind { Reject, Warning, AutoAdd, TrustOnFirstUseWithPin }
$struct: SshJumpHost { str hostname; u16 port; str username; Option[str] key_filename; }

# ---------- authentication methods (RFC 4252, 4256, 4462, OpenSSH certs and FIDO) ----------
$enum: SshAuthMethod { None, Password, PublicKey, KeyboardInteractive, HostBased, GssApiWithMic, GssApiKeyex }
$struct: SshInteractivePrompt { str name; str instructions; $list[(str, bool)] prompts; }       # (text, echo)
$trait: SshInteractiveHandler { $fn:"respond"(&mut self, SshInteractivePrompt p) -> Result[$list[str], AuthenticationException]; }
$cls: "SshAuthExtras" {
    $mtd:"auth_none"(&mut self, str username) -> Result[$list[SshAuthMethod], AuthenticationException];     # probe: server's remaining methods
    $mtd:"auth_interactive"(&mut self, str username, &mut dyn SshInteractiveHandler h) -> Result[void, AuthenticationException];
    $mtd:"auth_gssapi_with_mic"(&mut self, str username, str gss_host, bool deleg) -> Result[void, AuthenticationException];
    $mtd:"auth_publickey_cert"(&mut self, str username, &dyn ParamikoPKey key, &SshCertificate cert) -> Result[void, AuthenticationException];
    $mtd:"auth_agent"(&mut self, str username) -> Result[void, AuthenticationException];                    # tries each agent key
    $mtd:"auth_multi"(&mut self, str username, &$list[SshAuthMethod] required_sequence) -> Result[void, AuthenticationException];   # AuthenticationMethods "publickey,password" partial success
    $mtd:"remaining_methods"($self_ref) -> $list[SshAuthMethod];
    $mtd:"is_authenticated"($self_ref) -> bool;
    $mtd:"get_username"($self_ref) -> Option[str];
}
$cls: "SshCertificate" {                                                           # OpenSSH user/host certificate (*-cert-v01@openssh.com)
    $static $method: "parse"(&$buf[u8] blob) -> Result[SshCertificate, SSHException];
    $mtd:"key_id"($self_ref) -> str;   $mtd:"serial"($self_ref) -> u64;   $mtd:"is_host_cert"($self_ref) -> bool;
    $mtd:"valid_principals"($self_ref) -> $list[str];
    $mtd:"valid_after"($self_ref) -> u64;   $mtd:"valid_before"($self_ref) -> u64;
    $mtd:"critical_options"($self_ref) -> $dict[str, str];   $mtd:"extensions"($self_ref) -> $dict[str, str];
    $mtd:"verify_signed_by"($self_ref, &dyn ParamikoPKey ca_key) -> bool;
}
$cls: "SkEd25519Key" $impl ParamikoPKey {                                           # FIDO2 resident / non-resident key; signing touches the authenticator
    $static $method: "from_private_key_file"(str filename, Option[str] passphrase <- None) -> Result[SkEd25519Key, SSHException];
    $mtd:"get_name"() -> str;  $mtd:"get_bits"() -> u32;  $mtd:"get_fingerprint"() -> $buf[u8];  $mtd:"sign_ssh_data"(&$buf[u8] d) -> $buf[u8];  $mtd:"verify_ssh_sig"(&$buf[u8] d, &$buf[u8] m) -> bool;
}
$cls: "SshKeyIo" {
    $static $method: "load_openssh_private"(&$buf[u8] pem, Option[str] passphrase) -> Result[$own dyn ParamikoPKey, SSHException];   # "openssh-key-v1", bcrypt_pbkdf + aes256-ctr/chacha20; PKCS#8 and PKCS#1 PEM, PuTTY .ppk v3
    $static $method: "load_public"(str authorized_keys_line) -> Result[$own dyn ParamikoPKey, SSHException];
    $static $method: "export_openssh_private"(&dyn ParamikoPKey k, Option[str] passphrase, u32 bcrypt_rounds <- 16u32) -> Result[$buf[u8], SSHException];
    $static $method: "fingerprint_sha256"(&dyn ParamikoPKey k) -> str;           # "SHA256:" + unpadded base64
    $static $method: "fingerprint_md5"(&dyn ParamikoPKey k) -> str;              # legacy display only
    $static $method: "generate_ed25519"() -> Ed25519Key;
    $static $method: "generate_ecdsa"(u16 curve_bits <- 256u16) -> ECDSAKey;
}
$cls: "KnownHosts" {                                                              # OpenSSH known_hosts: hashed hosts (|1|salt|hash), [host]:port, wildcards, @cert-authority, @revoked
    $static $method: "load"(str path) -> Result[KnownHosts, SSHException];
    $mtd:"check"($self_ref, str hostname, u16 port, &dyn ParamikoPKey key) -> SshHostKeyCheck;
    $mtd:"add"(&mut self, str hostname, u16 port, &dyn ParamikoPKey key, bool hash_hostname <- true) -> void;
    $async $mtd:"save_atomic"(&self, str path) -> Result[void, AnyError];
}
$enum: SshHostKeyCheck { Match, Unknown, Mismatch, Revoked, CaTrusted }

# ---------- client/transport additions ----------
$cls: "SSHClientExtras" {
    $async $mtd:"connect_with"(&mut self, SshConnectOptions opts) -> Result[void, AuthenticationException];       # full option form of SSHClient.connect
    $mtd:"load_host_keys_from"(&mut self, &KnownHosts kh) -> Result[void, SSHException];
    $mtd:"save_host_keys"(&self, str filename) -> Result[void, SSHException];
    $mtd:"set_algorithm_policy"(&mut self, SshAlgorithmPolicy p) -> void;
    $mtd:"exec_command_collect"(&mut self, str command, Option[f64] timeout <- None, usize max_output_bytes <- 67108864usize) -> Result[(i32, $buf[u8], $buf[u8]), SSHException];   # (exit status, stdout, stderr)
}
$cls: "SSHTransportExtras" {
    $mtd:"negotiated_kex"($self_ref) -> str;   $mtd:"negotiated_cipher"($self_ref) -> str;   $mtd:"negotiated_mac"($self_ref) -> Option[str];
    $mtd:"negotiated_host_key_algorithm"($self_ref) -> str;   $mtd:"remote_version"($self_ref) -> str;   $mtd:"server_extensions"($self_ref) -> $list[str];
    $mtd:"rekey_now"(&mut self) -> Result[void, SSHException];
    $mtd:"bytes_since_rekey"($self_ref) -> u64;
    $mtd:"get_banner"($self_ref) -> Option[str];
}

# ---------- channels, forwarding, agent forwarding, window ----------
$cls: "SshForwarding" {
    $async $mtd:"open_direct_tcpip"(&mut self, str dest_host, u16 dest_port, str src_host, u16 src_port) -> Result[SSHChannel, SSHException];     # ssh -L
    $async $mtd:"request_remote_forward"(&mut self, str bind_addr, u16 bind_port, fn(SSHChannel, SocketAddr) -> void on_connection) -> Result[u16, SSHException];   # ssh -R, returns the bound port (0 = server picks)
    $async $mtd:"cancel_remote_forward"(&mut self, str bind_addr, u16 bind_port) -> Result[void, SSHException];
    $async $mtd:"open_direct_streamlocal"(&mut self, str socket_path) -> Result[SSHChannel, SSHException];                                              # direct-streamlocal@openssh.com
    $async $mtd:"request_agent_forwarding"(&mut self, &mut SSHChannel ch) -> Result[void, SSHException];                                                  # default off; refuses when the agent has confirm-constrained keys
    $async $mtd:"request_x11"(&mut self, &mut SSHChannel ch, u32 screen <- 0u32) -> Result[void, SSHException];                                          # N-A on headless targets: returns ERR_NETAUTO_FORWARD_REFUSED
    $async $mtd:"serve_socks5"(&mut self, SocketAddr listen) -> Result[SocksForwarder, SSHException];                                                     # ssh -D
}
$cls: "SocksForwarder" { $mtd:"local_addr"($self_ref) -> SocketAddr; $async $mtd:"close"(&mut self) -> void; }
$struct: SshChannelParams { u32 window_size; u32 max_packet_size; }                  # defaults 2 MiB / 32 KiB (OpenSSH-like); windows adjust at half-consumed
$cls: "SSHChannelExtras" {
    $mtd:"resize_pty"(&mut self, u32 width, u32 height, u32 px_width <- 0u32, u32 px_height <- 0u32) -> Result[void, SSHException];
    $mtd:"send_stderr"(&mut self, &$buf[u8] s) -> Result[usize, SSHException];
    $mtd:"recv_stderr"(&mut self, usize nbytes) -> Result[$buf[u8], SSHException];
    $mtd:"recv_exit_signal"(&mut self) -> Option[(str, bool, str)];                  # (signal name, core dumped, message)
    $mtd:"set_environment_variable"(&mut self, str name, str value) -> Result[void, SSHException];       # honoured only if server AcceptEnv allows
    $mtd:"shutdown_write"(&mut self) -> Result[void, SSHException];                                      # EOF
    $mtd:"request_subsystem"(&mut self, str name) -> Result[void, SSHException];                        # "sftp", "netconf"
    $mtd:"send_break"(&mut self, u32 length_ms) -> Result[void, SSHException];
    $mtd:"exit_status_ready"($self_ref) -> bool;
    $mtd:"closed"($self_ref) -> bool;
}

# ---------- SFTP depth (draft-ietf-secsh-filexfer-02, protocol v3, OpenSSH extensions) ----------
$enum: SftpStatus : u32 { Ok = 0, Eof = 1, NoSuchFile = 2, PermissionDenied = 3, Failure = 4, BadMessage = 5, NoConnection = 6, ConnectionLost = 7, OpUnsupported = 8 }
$struct: SftpLimits { u64 packet_length; u64 read_length; u64 write_length; u64 open_handles; }            # "limits@openssh.com"
$struct: SftpStatVfs { u64 bsize; u64 frsize; u64 blocks; u64 bfree; u64 bavail; u64 files; u64 ffree; u64 favail; u64 namemax; u64 flag; }
$cls: "SFTPClientExtras" {
    $mtd:"rename"(&mut self, str oldpath, str newpath) -> Result[void, SSHException];                       # fails if newpath exists
    $mtd:"posix_rename"(&mut self, str oldpath, str newpath) -> Result[void, SSHException];                 # "posix-rename@openssh.com": atomic overwrite; ERR_NETAUTO_SFTP if extension absent
    $mtd:"chmod"(&mut self, str path, u32 mode) -> Result[void, SSHException];
    $mtd:"chown"(&mut self, str path, u32 uid, u32 gid) -> Result[void, SSHException];
    $mtd:"utime"(&mut self, str path, Option[(i64, i64)] times) -> Result[void, SSHException];
    $mtd:"truncate"(&mut self, str path, u64 size) -> Result[void, SSHException];
    $mtd:"symlink"(&mut self, str source, str dest) -> Result[void, SSHException];
    $mtd:"readlink"(&mut self, str path) -> Result[str, SSHException];
    $mtd:"normalize"(&mut self, str path) -> Result[str, SSHException];                                     # realpath
    $mtd:"lstat"(&mut self, str path) -> Result[SFTPAttributes, SSHException];
    $mtd:"rmdir"(&mut self, str path) -> Result[void, SSHException];
    $mtd:"listdir"(&mut self, str path <- ".") -> Result[$list[str], SSHException];
    $mtd:"chdir"(&mut self, Option[str] path) -> Result[void, SSHException];
    $mtd:"getcwd"($self_ref) -> Option[str];
    $mtd:"getfo"(&mut self, str remotepath, $own dyn $std::io::Writer sink, Option[fn(u64, u64) -> void] callback <- None, bool prefetch <- true, Option[u32] max_concurrent_prefetch_requests <- None) -> Result[u64, SSHException];
    $mtd:"putfo"(&mut self, $own dyn $std::io::Reader src, str remotepath, Option[u64] file_size <- None, Option[fn(u64, u64) -> void] callback <- None, bool confirm <- true) -> Result[SFTPAttributes, SSHException];
    $mtd:"hardlink"(&mut self, str oldpath, str newpath) -> Result[void, SSHException];                      # "hardlink@openssh.com"
    $mtd:"statvfs"(&mut self, str path) -> Result[SftpStatVfs, SSHException];                               # "statvfs@openssh.com"
    $mtd:"fsync"(&mut self, &SFTPFile f) -> Result[void, SSHException];                                     # "fsync@openssh.com"; SYNC-GATE-equivalent durability fence on the server
    $mtd:"limits"(&mut self) -> Result[SftpLimits, SSHException];
    $mtd:"set_pipeline_depth"(&mut self, u32 outstanding_requests) -> void;                                  # default 64 outstanding 32 KiB reads/writes (window-limited)
}
$cls: "SFTPFileExtras" {
    $mtd:"seek"(&mut self, i64 offset, u8 whence <- 0u8) -> Result[u64, SSHException];
    $mtd:"tell"($self_ref) -> u64;
    $mtd:"prefetch"(&mut self, Option[u64] file_size <- None, Option[u32] max_concurrent <- None) -> void;
    $mtd:"readv"(&mut self, &$list[(u64, u32)] chunks) -> Result[$list[$buf[u8]], SSHException];
    $mtd:"flush"(&mut self) -> Result[void, SSHException];
    $mtd:"stat"($self_ref) -> Result[SFTPAttributes, SSHException];
    $mtd:"truncate"(&mut self, u64 size) -> Result[void, SSHException];
    $mtd:"check"(&mut self, str hash_algorithm, u64 offset <- 0u64, u64 length <- 0u64, u32 block_size <- 0u32) -> Result[$buf[u8], SSHException];   # check-file extension
}
$cls: "SftpErrorMap" { $static $method: "from_status"(SftpStatus st, str message) -> SSHException; }        # NoSuchFile -> ERR_NETAUTO_SFTP with errno ENOENT, PermissionDenied -> EACCES, ...
```

Table (SFTP status -> mapping): `NoSuchFile` -> `ENOENT`; `PermissionDenied` -> `EACCES`; `Eof` -> end of read (not an error); `OpUnsupported` -> `ENOTSUP` (extension absent); `ConnectionLost`/`NoConnection` -> `ERR_NETAUTO_CHANNEL_CLOSED`; `Failure` -> generic with server text; `BadMessage` -> `ERR_NETAUTO_PROTOCOL_VIOLATION`.

---

# 4C. NETMIKO/SCRAPLI/NAPALM/NETCONF/NORNIR/TEXTFSM/IP-ADDRESSING DEPTH

```vetra
# ---------- Netmiko: full platform list, options, transports ----------
$enum: DevicePlatformExt {
    cisco_s300, cisco_wlc, cisco_ftd, cisco_viptela, cisco_xe_sdwan, aruba_os, aruba_osswitch, avaya_ers, avaya_vsp,
    brocade_fos, brocade_netiron, brocade_vdx, checkpoint_gaia, dell_force10, dell_os10, dell_os9, dell_powerconnect,
    extreme_exos, extreme_netiron, extreme_slx, f5_ltm, f5_tmsh, f5_linux, hp_comware, hp_procurve, huawei_vrp, huawei_smartax,
    juniper_screenos, mikrotik_routeros, mikrotik_switchos, mellanox_mlnxos, nokia_sros, nokia_srl, ubiquiti_edge, ubiquiti_edgeswitch,
    vyos, yamaha, zyxel_os, cumulus_linux, sonic, ruijie_os, ciena_saos, alcatel_aos, alcatel_sros, adtran_os, cdot_cros, netgear_prosafe
}
$enum: NetmikoTransportKind { Ssh, Telnet, Serial }                                  # Telnet requires `allow_insecure_transport: true`; refuses otherwise
$struct: NetmikoOptions {
    NetmikoTransportKind transport;  bool allow_insecure_transport;
    f64 conn_timeout;  f64 auth_timeout;  f64 banner_timeout;  f64 blocking_timeout;  f64 session_timeout;      # defaults 10, 10, 15, 20, 60
    f64 global_delay_factor;  bool fast_cli;                                      # fast_cli default true in v4: delay factor 0.1
    bool session_log_enabled;  bool session_log_record_writes;  $list[str] session_log_redact;              # secrets are masked by redact patterns (enable password, community strings)
    Option[str] ssh_config_file;  bool use_keys;  bool allow_agent;  Option[str] key_file;  Option[str] pass_phrase;
    bool disable_sha2_fix;  Option[str] serial_settings;                           # "9600 8N1" etc.
    bool auto_connect;  bool keepalive;
}
$cls: "BaseConnectionExtras" {
    $mtd:"read_until_pattern"(&mut self, str pattern, f64 read_timeout <- 10.0, bool re_flags_ignorecase <- false) -> Result[str, NetmikoTimeoutException];
    $mtd:"read_until_prompt"(&mut self, f64 read_timeout <- 10.0) -> Result[str, NetmikoTimeoutException];
    $mtd:"read_channel"(&mut self) -> str;
    $mtd:"write_channel"(&mut self, str out) -> void;
    $mtd:"send_command_expect"(&mut self, str command_string, Option[str] expect_string <- None) -> Result[str, NetmikoTimeoutException];    # alias of send_command
    $mtd:"strip_prompt"($self_ref, str output) -> str;
    $mtd:"strip_command"($self_ref, str command, str output) -> str;
    $mtd:"normalize_linefeeds"($self_ref, str output) -> str;
    $mtd:"set_terminal_width"(&mut self, u32 columns <- 511u32) -> Result[void, NetmikoTimeoutException];
    $mtd:"disable_paging"(&mut self) -> Result[void, NetmikoTimeoutException];        # "terminal length 0", "set cli screen-length 0", "terminal pager 0", ... per platform
    $mtd:"set_base_prompt"(&mut self) -> Result[str, NetmikoTimeoutException];
    $mtd:"check_enable_mode"($self_ref) -> bool;
    $mtd:"is_alive"($self_ref) -> bool;
    $mtd:"remote_conn_close"(&mut self) -> void;
    $mtd:"run_ttp"(&mut self, str command, str template) -> Result[Any, TextFsmError];
}
$cls: "NetmikoCiscoFileTransfer" {
    $static $method: "verify"(&mut BaseConnection ssh_conn, str source_file, str dest_file, str file_system <- "flash:", str hash <- "md5") -> Result[bool, SSHException];        # `verify /md5` on the device vs local digest
    $static $method: "disk_space"(&mut BaseConnection ssh_conn, str file_system, u64 needed) -> Result[bool, SSHException];
}

# ---------- Scrapli ----------
$enum: ScrapliTransportKind { System, Native, Telnet, Asyncssh, Serial }                # System = OpenSSH client subprocess with PTY (needs `$proc`); Native = $std::ssh
$struct: ScrapliPrivilegeLevel { str name; str pattern; Option[str] previous_priv; Option[str] deescalate; Option[str] escalate; bool escalate_auth; Option[str] escalate_prompt; }
$cls: "ScrapliChannel" {
    $mtd:"send_input"(&mut self, str channel_input, bool strip_prompt <- true, bool eager <- false, f64 timeout_ops <- 30.0) -> Result[str, NetmikoTimeoutException];
    $mtd:"send_input_and_read"(&mut self, str channel_input, f64 timeout_ops <- 30.0) -> Result[str, NetmikoTimeoutException];
    $mtd:"send_inputs_interact"(&mut self, &$list[(str, str, bool)] events, f64 timeout_ops <- 30.0) -> Result[str, NetmikoTimeoutException];     # (input, expected prompt, hidden response)
    $mtd:"get_prompt"(&mut self) -> Result[str, NetmikoTimeoutException];
}
$cls: "ScrapliNetworkDriverExtras" {
    $mtd:"acquire_priv"(&mut self, str target_priv) -> Result[void, SSHException];
    $mtd:"get_prompt"(&mut self) -> Result[str, NetmikoTimeoutException];
    $mtd:"send_commands"(&mut self, &$list[str] commands, bool stop_on_failed <- false) -> Result[$list[ScrapliResponse], NetmikoTimeoutException];
    $mtd:"send_config"(&mut self, str config, bool stop_on_failed <- false) -> Result[ScrapliResponse, NetmikoTimeoutException];
    $mtd:"send_interactive"(&mut self, &$list[(str, str, bool)] events) -> Result[ScrapliResponse, NetmikoTimeoutException];
    $mtd:"textfsm_parse_output"(&self, &ScrapliResponse r, str template_path) -> Result[$list[$dict[str, str]], TextFsmError];
    $mtd:"register_priv_level"(&mut self, ScrapliPrivilegeLevel lvl) -> void;
}
$struct: ScrapliResponse { str host; str channel_input; str raw_result; str result; f64 elapsed_s; bool failed; $list[str] failed_when_contains; }

# ---------- NAPALM remaining getters, exceptions and validation ----------
$cls: "NetworkDriverExtras" {
    $mtd:"get_ntp_peers"($self_ref) -> Result[$dict[str, Any], SSHException];
    $mtd:"get_ntp_servers"($self_ref) -> Result[$dict[str, Any], SSHException];
    $mtd:"get_ntp_stats"($self_ref) -> Result[$list[$dict[str, Any]], SSHException];
    $mtd:"get_snmp_information"($self_ref) -> Result[$dict[str, Any], SSHException];
    $mtd:"get_network_instances"($self_ref, str name <- "") -> Result[$dict[str, Any], SSHException];
    $mtd:"get_firewall_policies"($self_ref) -> Result[$dict[str, Any], SSHException];
    $mtd:"get_ipv6_neighbors_table"($self_ref) -> Result[$list[$dict[str, Any]], SSHException];
    $mtd:"get_probes_config"($self_ref) -> Result[$dict[str, Any], SSHException];
    $mtd:"get_probes_results"($self_ref) -> Result[$dict[str, Any], SSHException];
    $mtd:"get_bgp_config"($self_ref, str group <- "", str neighbor <- "") -> Result[$dict[str, Any], SSHException];
    $mtd:"cli"($self_ref, &$list[str] commands, bool encoding_text <- true) -> Result[$dict[str, str], SSHException];
    $mtd:"device_config_lock"(&mut self) -> Result[void, NapalmMergeConfigException];
    $mtd:"load_template"(&mut self, str template_name, &$dict[str, Any] vars) -> Result[void, NapalmMergeConfigException];       # Jinja2-class templates rendered by $std::template
    $mtd:"commit_confirm_timeout_s"($self_ref) -> u32;
    $mtd:"validate"($self_ref, &$dict[str, Any] validation_source) -> Result[$dict[str, Any], SSHException];                         # napalm.base.validate semantics: complies bool + per-getter diff
}
$struct: NapalmValidation { bool complies; $dict[str, Any] skipped; $dict[str, Any] results; }
$enum: NapalmFailureClass { ConnectionException, ConnectionClosedException, ReplaceConfigException, MergeConfigException, CommitConfirmException, CommandErrorException, LockError, UnlockError, ModuleImportError }    # classification only: mapped onto E7216..E7220 structs + NetAutoError

# ---------- NETCONF depth (RFC 6241, 6242, 5277, 8526, 7950 capabilities) ----------
$enum: NetconfFraming { Base10 = 0, Base11 = 1 }                                       # "]]>]]>" vs chunked; negotiated from <hello> capabilities
$struct: NetconfCapabilities {
    $list[str] server;  $list[str] client;
    bool candidate;  bool writable_running;  bool validate_1_1;  bool confirmed_commit_1_1;  bool rollback_on_error;  bool startup;  bool url;  bool xpath;  bool notification;  bool interleave;  bool with_defaults;
    NetconfFraming framing;
}
$cls: "NcclientManagerExtras" {
    $mtd:"server_capabilities"($self_ref) -> NetconfCapabilities;
    $mtd:"get"(&mut self, Option[str] filter_xml <- None, Option[str] filter_type <- None, Option[str] with_defaults <- None) -> Result[str, NetconfRpcError];
    $mtd:"get_schema"(&mut self, str identifier, Option[str] version <- None, Option[str] format <- None) -> Result[str, NetconfRpcError];      # ietf-netconf-monitoring
    $mtd:"copy_config"(&mut self, str source, str target) -> Result[str, NetconfRpcError];
    $mtd:"delete_config"(&mut self, str target) -> Result[str, NetconfRpcError];
    $mtd:"discard_changes"(&mut self) -> Result[str, NetconfRpcError];
    $mtd:"cancel_commit"(&mut self, Option[str] persist_id <- None) -> Result[str, NetconfRpcError];
    $mtd:"kill_session"(&mut self, u32 session_id) -> Result[str, NetconfRpcError];
    $mtd:"dispatch"(&mut self, str rpc_xml) -> Result[str, NetconfRpcError];                                       # arbitrary <rpc>; reply parsed with XmlSecurityPolicy::default_strict
    $mtd:"create_subscription"(&mut self, Option[str] stream <- None, Option[str] filter_xml <- None, Option[(i64, i64)] window <- None) -> Result[void, NetconfRpcError];
    $async $mtd:"take_notification"(&mut self, Option[f64] timeout <- None) -> Result[Option[str], NetconfRpcError];
    $mtd:"locked"(&mut self, str target) -> Result[NetconfLockGuard, NetconfRpcError];                              # RAII lock: unlock on $drop even on error
    $mtd:"timeout"($self_ref) -> f64;  $mtd:"set_timeout"(&mut self, f64 s) -> void;                                 # default 30.0
    $mtd:"session_id"($self_ref) -> u32;
    $mtd:"connected"($self_ref) -> bool;
}
$cls: "NetconfLockGuard" { $mtd:"target"($self_ref) -> str; }
$cls: "NetconfErrorTag" { $static $method: "parse"(str xml) -> NetconfRpcError; }                                    # error-type/-tag/-severity/-app-tag/-path/-message/-info

# ---------- Nornir depth ----------
$enum: NornirRunnerKind { Serial, Threaded, TcPool }                                    # Threaded = N worker routines (default 20); TcPool = $tc-scheduled nano-routines
$struct: NornirFilterExpr { str field; str op; Any value; }                              # op: eq | contains | startswith | endswith | any | in | gt | lt (F(site__eq="x") & F(role__contains="core") | ~F(...))
$cls: "NornirFilter" {
    $static $method: "f"(&$dict[str, Any] kwargs) -> NornirFilter;
    $mtd:"and_"($self_ref, &NornirFilter o) -> NornirFilter;  $mtd:"or_"($self_ref, &NornirFilter o) -> NornirFilter;  $mtd:"not_"($self_ref) -> NornirFilter;
}
$cls: "NornirGroup" { $field: str name; $field: $list[str] parents; $field: $dict[str, Any] data; $field: Option[str] platform; $field: Option[str] username; }
$cls: "NornirDefaults" { $field: $dict[str, Any] data; $field: Option[str] platform; $field: Option[str] username; $field: Option[u16] port; }
$cls: "NornirTask" { $field: str name; $field: NornirHost host; $field: $dict[str, Any] params; $mtd:"run"(&mut self, str sub_name, fn(&mut NornirTask) -> NornirResult sub_task) -> MultiResult; }
$cls: "MultiResult" { $field: $list[NornirResult] results; $mtd:"failed"($self_ref) -> bool; $mtd:"changed"($self_ref) -> bool; $mtd:"exception"($self_ref) -> Option[AnyError]; }
$cls: "NornirRunnerExtras" {
    $mtd:"run_with"(&mut self, NornirRunnerKind kind, u32 num_workers, fn(&mut NornirTask) -> NornirResult task, bool raise_on_error <- false) -> AggregatedResult;
    $mtd:"filter_with"(&mut self, NornirFilter f) -> NornirRunner;
    $mtd:"dict"($self_ref) -> $dict[str, Any];
    $mtd:"close_connections"(&mut self, bool on_good <- true, bool on_failed <- false) -> void;
    $static $method: "load_inventory_yaml"(str hosts_file, Option[str] groups_file, Option[str] defaults_file) -> Result[NornirInventory, SSHException];     # SimpleInventory; uses $std:$file:yaml (safe loader)
}
$fn:"nornir_print_result"(&AggregatedResult r, str vars <- "result") -> str;

# ---------- TextFSM template language ----------
$enum: TextFsmValueOption { Filldown, Required, List, Key, Fillup }
$enum: TextFsmAction { Next, Continue, Error, Clear, Clearall, Record, NoRecord }          # line action Next|Continue + record action Record|NoRecord|Clear|Clearall; "Error" aborts with message
$struct: TextFsmError { str message; Option[usize] template_line; Option[usize] input_line; }
$cls: "TextFsmTemplateExt" {
    $static $method: "from_str"(str template_text) -> Result[TextFsmTemplate, TextFsmError];           # ERR_NETAUTO_TEXTFSM_PARSE
    $mtd:"header"($self_ref) -> $list[str];
    $mtd:"reset"(&mut self) -> void;
    $mtd:"parse_text_to_dicts"($self_ref, str raw) -> Result[$list[$dict[str, Any]], TextFsmError];      # List values become lists
    $mtd:"states"($self_ref) -> $list[str];                                                               # "Start" mandatory; "EOF" implicit record unless "EOF" state is defined empty
}
# Template grammar (Google TextFSM): `Value [Option,...] NAME (regex)` lines, blank line, then `State` blocks with rules `^regex -> [LineAction.]RecordAction [NewState]`; $NAME substitution inside regexes; regexes run on the linear-time engine (no backreferences).

# ---------- ipaddress depth ----------
$struct: IpAddress { u128 value; u8 version; Option[u32] scope_id; }
$cls: "IpAddressOps" {
    $static $method: "parse"(str text) -> Result[IpAddress, NetAutoError];
    $mtd:"is_private"($self_ref) -> bool;  $mtd:"is_global"($self_ref) -> bool;  $mtd:"is_loopback"($self_ref) -> bool;  $mtd:"is_link_local"($self_ref) -> bool;  $mtd:"is_multicast"($self_ref) -> bool;  $mtd:"is_reserved"($self_ref) -> bool;
    $mtd:"reverse_pointer"($self_ref) -> str;  $mtd:"compressed"($self_ref) -> str;  $mtd:"exploded"($self_ref) -> str;
    $mtd:"ipv4_mapped"($self_ref) -> Option[IpAddress];
}
$cls: "IpNetworkExt" {
    $mtd:"contains"($self_ref, str address) -> bool;
    $mtd:"netmask"($self_ref) -> IpAddress;  $mtd:"hostmask"($self_ref) -> IpAddress;  $mtd:"network_address"($self_ref) -> IpAddress;  $mtd:"broadcast_address"($self_ref) -> Option[IpAddress];
    $mtd:"prefixlen"($self_ref) -> u8;  $mtd:"num_addresses"($self_ref) -> u128;
    $mtd:"supernet"($self_ref, u8 prefixlen_diff <- 1u8) -> Result[IpNetwork, NetAutoError];
    $mtd:"subnet_of"($self_ref, &IpNetwork other) -> bool;  $mtd:"supernet_of"($self_ref, &IpNetwork other) -> bool;
    $mtd:"address_exclude"($self_ref, &IpNetwork other) -> Result[$list[IpNetwork], NetAutoError];
    $mtd:"hosts_iter"($self_ref) -> $iter[IpAddress];                                       # /31 and /32 handled per RFC 3021; IPv6 excludes the subnet-router anycast only in hosts()
    $mtd:"with_prefixlen"($self_ref) -> str;  $mtd:"with_netmask"($self_ref) -> str;  $mtd:"with_hostmask"($self_ref) -> str;
}
$struct: IpInterface { IpAddress ip; IpNetwork network; }
$fn:"ip_collapse_addresses"(&$list[IpNetwork] nets) -> $list[IpNetwork];                    # merge adjacent/overlapping
$fn:"ip_summarize_address_range"(IpAddress first, IpAddress last) -> Result[$list[IpNetwork], NetAutoError];
$fn:"ip_network"(str cidr, bool strict <- true) -> Result[IpNetwork, NetAutoError];         # strict: host bits set -> ERR_NETAUTO_ADDRESS_INVALID
```

---

# 5. DEVICE CONFIGURATION TRANSACTION FSM (`$stmac`) & COMPLETE `$export`

```vetra
$struct: $state_netdev_connected        { $id: 0; str host; str platform; }
$struct: $state_netdev_candidate_staged { $id: 1; str candidate_mode; }
$struct: $state_netdev_diff_verified    { $id: 2; str diff_preview; }
$struct: $state_netdev_committed        { $id: 3; u64 commit_epoch; }
$struct: $state_netdev_rolled_back      { $id: 4; str rollback_reason; }

$stmac: ($name <- "net_device_config_transaction_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_netdev_connected;
    $transition: ($from <- &$state_netdev_connected, $to <- &$state_netdev_candidate_staged, $guard <- (candidate_loaded == true)) { $current_state <- &$state_netdev_candidate_staged; }
    $transition: ($from <- &$state_netdev_candidate_staged, $to <- &$state_netdev_diff_verified, $guard <- (compare_config_reviewed == true)) { $current_state <- &$state_netdev_diff_verified; }
    $transition: ($from <- &$state_netdev_diff_verified, $to <- &$state_netdev_committed, $guard <- (commit_confirmed_ok == true)) { $current_state <- &$state_netdev_committed; }
    $transition: ($from <- &$state_netdev_diff_verified, $to <- &$state_netdev_rolled_back, $guard <- (discard_or_revert == true)) { $current_state <- &$state_netdev_rolled_back; }
}

$export: {
    MissingHostKeyPolicy, AutoAddPolicy, RejectPolicy, WarningPolicy,
    ParamikoPKey, RSAKey, Ed25519Key, ECDSAKey, DSSKey,
    SSHAgent, HostKeys, SSHConfig, ProxyCommand, ChannelFile, SSHChannel, SSHTransport,
    SFTPAttributes, SFTPFile, SFTPClient, SSHClient,
    DevicePlatform, BaseConnection, ConnectHandler, SSHDetect, NetmikoFileTransfer, netmiko_redispatch,
    NapalmFacts, NetworkDriver, IOSDriver, EOSDriver, NXOSDriver, JunosDriver, IOSXRDriver, get_network_driver,
    IpNetwork, TextFsmTemplate, NcclientManager, ScrapliDriver,
    NornirHost, NornirInventory, NornirResult, AggregatedResult, NornirRunner,
    $state_netdev_connected, $state_netdev_candidate_staged, $state_netdev_diff_verified,
    $state_netdev_committed, $state_netdev_rolled_back,
    net_device_config_transaction_fsm,
    NetAutoError, SshAlgorithmPolicy, ssh_fips_policy, SshConnectOptions, SshHostKeyPolicyKind, SshJumpHost, SshAuthMethod, SshInteractivePrompt, SshInteractiveHandler,
    SshAuthExtras, SSHClientExtras, SSHTransportExtras, SshCertificate, SkEd25519Key, SshKeyIo, KnownHosts, SshHostKeyCheck, SshForwarding, SocksForwarder, SshChannelParams, SSHChannelExtras,
    SftpStatus, SftpLimits, SftpStatVfs, SFTPClientExtras, SFTPFileExtras, SftpErrorMap,
    DevicePlatformExt, NetmikoTransportKind, NetmikoOptions, BaseConnectionExtras, NetmikoCiscoFileTransfer,
    ScrapliTransportKind, ScrapliPrivilegeLevel, ScrapliChannel, ScrapliNetworkDriverExtras, ScrapliResponse,
    NetworkDriverExtras, NapalmValidation, NapalmFailureClass, NetconfFraming, NetconfCapabilities, NcclientManagerExtras, NetconfLockGuard, NetconfErrorTag,
    NornirRunnerKind, NornirFilterExpr, NornirFilter, NornirGroup, NornirDefaults, NornirTask, MultiResult, NornirRunnerExtras, nornir_print_result,
    TextFsmValueOption, TextFsmAction, TextFsmError, TextFsmTemplateExt, IpAddress, IpAddressOps, IpNetworkExt, IpInterface,
    ip_collapse_addresses, ip_summarize_address_range, ip_network
};
```

---

# 6. END-TO-END WORKED EXAMPLE

```vetra
at $env:$path::$default <- "std.napalm" get { "get_network_driver", "NetworkDriver" }

$async $fn:"safe_bgp_rollout"(str switch_ip, str user, str pass, str snippet) -> Result[str, SSHException] {
    $var: $own dyn NetworkDriver dev <- get_network_driver("eos")?;
    dev.open().await?;
    dev.load_merge_candidate(None, Some(snippet)).await?;
    $var: str diff <- dev.compare_config().await;
    dev.commit_config("automated rollout", true).await?;   # revert_in_secs semantics: confirmed commit
    dev.close().await;
    $ret Ok(diff);
}
```

---

# 7. EXTENDED API REFERENCE: ERRORS, SECURITY, OWNERSHIP, EDGE CASES, PLATFORM, PARITY & TESTS (`$std::ssh`, `netmiko`, `napalm`, `netconf`, `nornir`)

## 7.1 Error enum `NetAutoError` (`E7330..E7349`)

> **Convention (`ERR-RANGE`)**: `NetAutoError` -> `@error_band("E7330..E7349")` (slot of [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) section 8.12, prefix `ERR_NETAUTO_`; registry note: the slot-width table lists the NETCORE block `E7300..E7399`). All 20 slots are used. The protocol-facing exception structs of the NETCLIENT legacy set keep their reserved codes and are what the signatures above return: `SSHException` (`E7216`), `AuthenticationException` (`E7217`), `NetmikoTimeoutException` (`E7218`), `NapalmMergeConfigException` (`E7219`), `NetconfRpcError` (`E7220`) ([`std-errors-and-exceptions-library.md`](../core/std-errors-and-exceptions-library.md) section 13.4). `NetAutoError` is the symbolic classification (`kind()` on each struct) and the error type of the pure-library operations (`IpAddress.parse`, TextFSM compile, inventory validation).

```vetra
@error_band("E7330..E7349")
$enum: NetAutoError : u16 {
    ERR_NETAUTO_AUTH_FAILED             = 7330,   # password / publickey / keyboard-interactive / GSSAPI authentication failed
    ERR_NETAUTO_HOST_KEY_MISMATCH       = 7331,   # RejectPolicy: server key absent from known_hosts or changed (possible MITM)
    ERR_NETAUTO_CHANNEL_CLOSED          = 7332,   # remote closed SSH/NETCONF channel mid-command; SFTP connection lost
    ERR_NETAUTO_READ_TIMEOUT            = 7333,   # prompt/pattern not seen within read_timeout, or banner/auth timeout
    ERR_NETAUTO_ENABLE_MODE_FAILED      = 7334,   # privilege escalation (enable secret) rejected
    ERR_NETAUTO_COMMIT_FAILED           = 7335,   # candidate commit failed; rollback attempted
    ERR_NETAUTO_NETCONF_RPC_ERROR       = 7336,   # <rpc-error> returned by the NETCONF server
    ERR_NETAUTO_SFTP                    = 7337,   # SFTP status error (ENOENT, EACCES, extension absent, checksum mismatch)
    ERR_NETAUTO_TEXTFSM_PARSE           = 7338,   # TextFSM template syntax invalid, or FSM error action reached
    ERR_NETAUTO_KEX_NEGOTIATION_FAILED  = 7339,   # no common kex/host-key/cipher/mac/compression algorithm under SshAlgorithmPolicy
    ERR_NETAUTO_PROTOCOL_VIOLATION      = 7340,   # malformed packet, MAC failure, strict-kex sequence violation, oversized packet
    ERR_NETAUTO_KEY_FORMAT_INVALID      = 7341,   # unsupported/corrupt private key, wrong passphrase, key below min_rsa_bits
    ERR_NETAUTO_FORWARD_REFUSED         = 7342,   # port/agent/X11/streamlocal forward rejected by server or policy
    ERR_NETAUTO_UNKNOWN_PLATFORM        = 7343,   # DevicePlatform / NAPALM driver / Scrapli platform not registered
    ERR_NETAUTO_CONFIG_LOCKED           = 7344,   # candidate/running lock held by another session, or commit in progress
    ERR_NETAUTO_INVENTORY_INVALID       = 7345,   # Nornir inventory/group cycle, missing host field, bad filter expression
    ERR_NETAUTO_VALIDATION_FAILED       = 7346,   # NAPALM compliance/validate report not compliant (when raise_on_noncompliant)
    ERR_NETAUTO_ADDRESS_INVALID         = 7347,   # IP address/network parse error, host bits set under strict
    ERR_NETAUTO_CAPABILITY_MISSING      = 7348,   # NETCONF capability (:candidate, :confirmed-commit) or SFTP extension not offered
    ERR_NETAUTO_LIMIT_EXCEEDED          = 7349    # output buffer / channel window / inventory size / SOCKS connections cap
}
```

| Legacy variant (round 1) | Now |
| :--- | :--- |
| `AuthFailed`=7330, `HostKeyMismatch`=7331, `ChannelClosed`=7332, `ReadTimeout`=7333, `EnableModeFailed`=7334, `CommitFailed`=7335, `NetconfRpcError`=7336, `SftpError`=7337, `TextFsmParseError`=7338 | `ERR_NETAUTO_*` of the same numbers |

Mapping of the legacy structs: `SSHException` -> `PROTOCOL_VIOLATION | KEX_NEGOTIATION_FAILED | CHANNEL_CLOSED | SFTP | FORWARD_REFUSED`; `AuthenticationException` -> `AUTH_FAILED | KEY_FORMAT_INVALID`; `NetmikoTimeoutException` -> `READ_TIMEOUT`; `NapalmMergeConfigException` -> `COMMIT_FAILED | CONFIG_LOCKED | VALIDATION_FAILED`; `NetconfRpcError` -> `NETCONF_RPC_ERROR | CAPABILITY_MISSING`.

## 7.2 Security contract

| Rule | Behaviour |
| :--- | :--- |
| Host key verification | default `SshHostKeyPolicyKind::Reject`; `AutoAdd` and `Warning` emit a `$warn` diagnostic and are disabled in `$release` profiles unless `allow_insecure_policy` is set in the project manifest; `TrustOnFirstUseWithPin` stores the key fingerprint and rejects any later change |
| Algorithms | defaults exclude every SHA-1, CBC, 3DES, DSS, MD5 and group1/group14-sha1 option; `allow_legacy: true` re-enables them per connection and logs once per host (many legacy network OSes need it) |
| Terrapin (CVE-2023-48795) | `strict_kex` default true: sequence numbers reset at `NEWKEYS`, unexpected messages during key exchange abort with `ERR_NETAUTO_PROTOCOL_VIOLATION`; peers without `kex-strict-s-v00@openssh.com` are still accepted only when ChaCha20-Poly1305 and CBC-ETM are disabled |
| Secrets | passwords, passphrases and private keys live in `Zeroizing` memory in `$tier1_secure_sram` where available, are `$secure_zero`-ed after use and on `$drop`, never appear in logs or `Debug`; Netmiko session logs mask `session_log_redact` patterns and the enable/login secrets |
| Key files | files with group/other-readable permissions on POSIX are refused (`ERR_NETAUTO_KEY_FORMAT_INVALID` with a permission message) |
| Agent | agent forwarding is off unless requested per channel; agent keys with confirm constraint prompt through the agent |
| Telnet/serial | Telnet transport needs `allow_insecure_transport`; serial opens the device exclusively |
| Remote output | device output is untrusted: ANSI/OSC escape sequences are stripped from `send_command` results unless `keep_ansi`; size capped by `max_output_bytes` (default 64 MiB, `ERR_NETAUTO_LIMIT_EXCEEDED`) |
| NETCONF XML | replies parsed with `XmlSecurityPolicy::default_strict` (no DTD, no entities); framing length limited to 64 MiB |

## 7.3 Ownership, tiers, thread-safety & complexity

| Type / Class | Ownership & lifecycle | `$vmem` tier | Thread-safety | Complexity / notes |
| :--- | :--- | :--- | :--- | :--- |
| `SSHClient` / `SSHTransport` | owns TCP socket + cipher state; sends `SSH_MSG_DISCONNECT` on `$drop` | session keys `$tier1_secure_sram`; packet buffers `$tier2_dram` | transport multiplexes channels across routines; one `SSHChannel` is `&mut self` | KEX O(1) (curve25519 ~50 us per side), stream O(len); AEAD/AES-NI/ARMv8-crypto accelerated |
| `ParamikoPKey` implementations | private scalar in `Zeroizing`; wiped on `$drop` | `$tier1_secure_sram` | `Sync` (immutable; sign is constant-time) | Ed25519 sign ~50 us, verify ~120 us (reference x86-64) |
| `SFTPClient` | shares the transport's channel; request ids pipelined | read-ahead window `$tier2_dram` (default 64 x 32 KiB = 2 MiB) | `&mut self` per client; use several clients for parallel transfers | throughput bounded by min(window/RTT, link) |
| `BaseConnection` / `NetworkDriver` / `ScrapliDriver` | owns one CLI/NETCONF session + candidate lock (released on `$drop`, uncommitted candidate discarded) | `$tier2_dram` | `&mut self` per device | read loop is event-driven, no polling sleeps; prompt detection O(new bytes) |
| `NornirRunner` | fans out one routine per host (bounded by `num_workers`) | per-host result arena | results merged into `AggregatedResult` after join; hosts never share a connection | O(hosts / workers x per-host time) |
| `TextFsmTemplate` | immutable compiled; `parse_text` allocates only the result | - | `Sync` | O(lines x rules in state) |
| `IpNetwork` / `IpAddress` | value types | registers | `Sync` | O(1) except `address_exclude`/`collapse` O(n log n) |

## 7.4 Edge cases & normative behaviours

| Case | Required behaviour |
| :--- | :--- |
| Default `MissingHostKeyPolicy` | `RejectPolicy`; `AutoAddPolicy` emits `$warn` |
| Netmiko pagination | paging disabled on connect (`disable_paging`), terminal width set to 511 where supported; if a `---- More ----` prompt is still seen the driver sends space until the prompt returns |
| Netmiko `send_command` prompt detection | waits for the base prompt (or `expect_string`) with `read_timeout`; on timeout returns `ERR_NETAUTO_READ_TIMEOUT` carrying the partial output; never returns a truncated result as success |
| `send_config_set` error detection | after each line the output is scanned for the platform's error regex (`% Invalid input`, `% Ambiguous command`, `syntax error`); `error_pattern` overrides; the failing line number is reported and config mode is exited |
| `commit_config` failure | automatically `rollback()`/`discard_config()` and `Err(ERR_NETAUTO_COMMIT_FAILED)`; with `revert_in_secs` the device auto-reverts unless `confirm_commit()` is called in time (confirmed-commit / `commit confirmed`) |
| NAPALM `replace` on devices without atomic replace | emulated through a staged file + `configure replace`; if unsupported -> `ERR_NETAUTO_CAPABILITY_MISSING` |
| NETCONF `:candidate` absent | `edit_config(target="running")` only if `:writable-running`; else `ERR_NETAUTO_CAPABILITY_MISSING` |
| NETCONF lock contention | `lock` returns `ERR_NETAUTO_CONFIG_LOCKED` with the holder session id (from `<error-info>`); `locked()` guard unlocks on drop even after errors |
| `NornirRunner` partial failure | failed hosts have `failed = true`; the runner continues unless `raise_on_error`; `failed_hosts()` lists them; connections of failed hosts are closed |
| `SSHAgent` with `SSH_AUTH_SOCK` unset | empty key list (no panic); Windows: Pageant then OpenSSH named pipe `\\.\pipe\openssh-ssh-agent` |
| SFTP `put` over an existing file | writes to the target path directly (like paramiko); `put_atomic` (temp + `posix_rename`) is available when the extension exists |
| SFTP large reads | pipelined `prefetch`; a short read before EOF is retried; checksum verification with `check-file` when offered |
| Keepalive timeout | `keepalive_count_max` unanswered `keepalive@openssh.com` requests -> `ERR_NETAUTO_CHANNEL_CLOSED`, all channels fail with the same error |
| Windows host (OpenSSH for Windows, PowerShell prompt) | `DevicePlatform::linux` driver with `prompt_regex` override; no PTY-resize requests |
| IPv6 zone ids | preserved in `IpAddress.scope_id`; network membership ignores scope |
| `IpNetwork.parse` strict | host bits set (`10.1.1.5/24`) -> `ERR_NETAUTO_ADDRESS_INVALID`; use `ip_network(cidr, strict: false)` |
| TextFSM `Required` value missing | record dropped; `Filldown` values persist until cleared; `EOF` implicitly records (unless an explicit empty `EOF` state) |

## 7.5 Platform notes

- **SSH config & agent**: reads `~/.ssh/config` (`Host` patterns, `ProxyJump`, `ProxyCommand`, `IdentityFile`, `IdentitiesOnly`, `HostName`, `Port`, `User`, `HostKeyAlgorithms`, `KexAlgorithms`, `Ciphers`, `MACs`, `Include`, `Match host`) and `SSH_AUTH_SOCK` on POSIX, Pageant/OpenSSH named pipe on Windows.
- **x86-64 / ARM64**: AES-NI + PCLMULQDQ / ARMv8 AES+PMULL for AES-GCM, SHA-NI / ARMv8 SHA2 for HMAC-SHA2, AVX2/NEON ChaCha20; constant-time scalar fallbacks.
- **Serial**: RS-232 console via `$std::driver::serial` with 8N1 default; `break` sequence through `send_break`.
- **GPU/TPU**: not applicable.

## 7.6 Migration table (upstream -> Vetra)

| Concept | Vetra | C (`libssh2`, `libssh`) | C++ (`libssh`, `Boost.Asio`) | Java (`Apache MINA SSHD`, `JSch`, `NETCONF4J`) | Python | Rust |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| SSH2 client | `SSHClient`, `SSHTransport` | `libssh2_session_*` | `ssh::Session` | `SshClient`, `JSch.Session` | `paramiko.SSHClient`, `asyncssh` | `russh`, `ssh2`, `thrussh` |
| SFTP | `SFTPClient` | `libssh2_sftp_*` | `ssh::Sftp` | `SftpClient`, `ChannelSftp` | `paramiko.SFTPClient` | `russh-sftp`, `ssh2::Sftp` |
| Host keys | `KnownHosts`, `SshHostKeyPolicyKind` | `libssh2_knownhost_*` | `ssh_session_is_known_server` | `KnownHostsServerKeyVerifier` | `HostKeys`, `MissingHostKeyPolicy` | `known_hosts` crate |
| CLI automation | `ConnectHandler`, `ScrapliDriver` | none | none | `ExpectJ` | `netmiko`, `scrapli` | `rexpect` |
| Vendor-neutral config | `NetworkDriver` | none | none | none | `napalm` | none |
| NETCONF | `NcclientManager` | `libnetconf2` | `libyang-cpp` | `netconf4j` | `ncclient` | `netconf-rs` |
| Fleet runner | `NornirRunner` | none | none | `ExecutorService` | `nornir` | `rayon` + `russh` |
| Parsing | `TextFsmTemplate` | none | none | none | `textfsm`, `ttp`, `ntc-templates` | `regex` + custom |
| IP math | `IpNetwork`, `IpAddress` | `inet_pton` | `boost::asio::ip` | `java.net.InetAddress`, `IPAddress` | `ipaddress`, `netaddr` | `ipnet`, `ipnetwork` |
| Not provided | Cisco Genie parsers and pyATS (vendor-proprietary); TTP template engine; RESTCONF/gNMI/gNOI clients (use [`std-http-client-library.md`](std-http-client-library.md) and the gRPC support of [`std-backend-api-library.md`](../backend/std-backend-api-library.md)); YANG model compiler (RFC 7950 parser: not in scope); SCP protocol (SFTP only; `NetmikoFileTransfer` verifies via device-side hash); `paramiko.Agent` socket server; Telnet as a default transport | | | | | |

## 7.7 Test & benchmark guidance

```vetra
$test: "netautoerror_codes_are_absolute" {
    assert_eq(NetAutoError::ERR_NETAUTO_AUTH_FAILED as u16, 7330u16);
    assert_eq(NetAutoError::ERR_NETAUTO_TEXTFSM_PARSE as u16, 7338u16);
    assert_eq(NetAutoError::ERR_NETAUTO_LIMIT_EXCEEDED as u16, 7349u16);
}

$test: "ipnetwork_strict_and_membership" {
    $var: IpNetwork net <- IpNetwork::parse("10.20.0.0/16").unwrap();
    assert_true(net.contains("10.20.42.1"));
    assert_false(net.contains("10.21.0.1"));
    assert_eq(ip_network("10.1.1.5/24", true).unwrap_err(), NetAutoError::ERR_NETAUTO_ADDRESS_INVALID);
    assert_eq(ip_network("10.1.1.5/24", false).unwrap().network_address().to_string(), "10.1.1.0");
}

$test: "textfsm_parse_interface_table" {
    $var: TextFsmTemplate tpl <- TextFsmTemplate::from_str("Value IFACE (\\S+)\nValue STATE (up|down)\n\nStart\n  ^${IFACE} is ${STATE} -> Record\n").unwrap();
    $var: $list[$dict[str, str]] rows <- tpl.parse_text("Eth1/1 is up\nEth1/2 is down\n");
    assert_eq(rows.len(), 2usize);
    assert_eq(rows[1]["STATE"], "down");
}

$test: "ssh_policy_rejects_legacy_algorithms_by_default" {
    $var: SshAlgorithmPolicy p <- SshAlgorithmPolicy::default();
    assert_false(p.kex.contains("diffie-hellman-group1-sha1"));
    assert_false(p.ciphers.contains("aes128-cbc"));
    assert_true(p.strict_kex);
}

$test: "ssh_kex_with_loopback_server_fixture_negotiates_curve25519" {
    $var: SshServerFixture srv <- $std::testing::ssh_server_fixture(SshAlgorithmPolicy::default()).await.unwrap();
    $var: SSHClient c <- SSHClient::new();
    c.set_missing_host_key_policy($own RejectPolicy::new());
    c.load_host_keys_from(&srv.known_hosts()).unwrap();
    c.connect(srv.host(), srv.port(), Some("test"), None, Some(srv.client_key()), None, Some(5.0), None).await.unwrap();
    assert_eq(c.get_transport().unwrap().negotiated_kex(), "curve25519-sha256");
}

$bench: "sftp_put_1gib_pipelined"(iterations: 3, warmup: 1) {
    $var: SFTPClient sftp <- bench_sftp_loopback().await.unwrap();
    black_box(sftp.put("testdata/1gib.bin", "/tmp/1gib.bin").await);
}

$bench: "textfsm_parse_1000_cli_lines"(iterations: 2000, warmup: 100) {
    $var: TextFsmTemplate tpl <- TextFsmTemplate::from_str("Value IFACE (\\S+)\nStart\n  ^${IFACE} is up -> Record\n").unwrap();
    black_box(tpl.parse_text(&sample_lines(1000usize)));
}
```

Fuzz targets: SSH packet parser/decryptor (strict-kex state machine), SFTP packet decoder, NETCONF framing decoder (base:1.0 and chunked), TextFSM template parser, `known_hosts` parser, OpenSSH key blob parser (zero panics, bounded allocation). Interop matrix (CI, loopback containers): OpenSSH 8.x/9.x sshd, Dropbear, Cisco IOS-XE/NX-OS emulators, Junos vMX, Arista cEOS, `netconf-console`.

## 7.8 Cross-links

[`std-crypto-library.md`](../crypto/std-crypto-library.md), [`std-crypto-dh-ecc-library.md`](../crypto/std-crypto-dh-ecc-library.md), [`std-crypto-symmetric-library.md`](../crypto/std-crypto-symmetric-library.md), [`std-crypto-pq-protocols-library.md`](../crypto/std-crypto-pq-protocols-library.md) (sntrup/ML-KEM hybrid kex), [`std-net-library.md`](std-net-library.md) (sockets, `SocketAddr`), [`std-file-xml-html-library.md`](../file/std-file-xml-html-library.md) (NETCONF XML), [`std-file-yaml-toml-ini-library.md`](../file/std-file-yaml-toml-ini-library.md) (Nornir inventory), [`network-engine.md`](../../engines/network-engine.md).
