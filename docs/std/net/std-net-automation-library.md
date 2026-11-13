# STANDARD NETWORK INFRASTRUCTURE AUTOMATION & SSH2/NETCONF LIBRARY ($std::net::automation, $std::ssh, $std::netmiko, $std::napalm, $std::nornir, $std::netconf)

- **NOTE**: This specification defines **`$std::net::automation`**, **`$std::ssh`** (full Python `paramiko` SSH2/SFTP parity), **`$std::netmiko`** (multi-vendor CLI automation over SSH/Serial), **`$std::napalm`** (unified multi-vendor configuration transaction & getter API), **`$std::nornir`** (threaded inventory runner), **`$std::netconf`** (`ncclient` RPCs), and **`TextFsmTemplate`/`ScrapliDriver`/`IpNetwork`**, registered natively in **`$default`** (spec `#112`).
- **NOTE**: Reuses cryptographic primitives from [`$std::crypto`](../crypto/std-crypto-library.md), raw sockets from [`$std::net`](std-net-library.md), SSH/device exception types (`E7216`–`E7220`) from [`$std::errors`](../core/std-errors-and-exceptions-library.md), and the multiplexed reactor / `$tier1_secure_sram` SSH key handling from [`network-engine.md`](../../engines/network-engine.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$const_time`, `$secure_zero`, `$self_ref`). Traditional dunder syntax is strictly forbidden.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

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

$cls: "SSHAgent"     { $static $method: "new"() -> SSHAgent; $mtd:"get_keys"($self_ref) -> $list[Box<dyn ParamikoPKey>]; $mtd:"close"(&mut self) -> void; }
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
    $mtd:"set_missing_host_key_policy"(&mut self, Box<dyn MissingHostKeyPolicy> policy) -> void;
    $mtd:"load_system_host_keys"(&mut self, Option[str] filename <- None) -> void;
    $mtd:"connect"(&mut self, str hostname, u16 port <- 22u16, Option[str] username <- None, Option[str] password <- None, Option[Box<dyn ParamikoPKey>] pkey <- None, Option[str] key_filename <- None, Option[f64] timeout <- None, Option[ProxyCommand] sock <- None) -> Result[void, AuthenticationException];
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

$fn:"get_network_driver"(str name) -> Result[Box<dyn NetworkDriver>, SSHException];
```

---

# 4. NORNIR, NETCONF (`ncclient`), SCRAPLI, TEXTFSM & IP ADDRESSING

```vetra
$cls: "IpNetwork" {
    $static $method: "parse"(str cidr) -> Result[IpNetwork, SSHException];
    $mtd:"hosts"($self_ref) -> $list[str];
    $mtd:"subnets"($self_ref, u8 new_prefix) -> $list[IpNetwork];
    $mtd:"overlaps"($self_ref, &IpNetwork other) -> bool;
}

$cls: "TextFsmTemplate" {
    $static $method: "from_file"(str template_path) -> Result[TextFsmTemplate, SSHException];
    $mtd:"parse_text"($self_ref, str raw_cli_output) -> $list[$dict[str, str]];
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
    net_device_config_transaction_fsm
};
```

---

# 6. END-TO-END WORKED EXAMPLE

```vetra
at $env:$path::$default <- "std.napalm" get { "get_network_driver", "NetworkDriver" }

$fn:"safe_bgp_rollout"(str switch_ip, str user, str pass, str snippet) -> Result[str, SSHException] {
    $var: Box<dyn NetworkDriver> dev <- get_network_driver("eos")?;
    dev.open()?;
    dev.load_merge_candidate(None, Some(snippet));
    $var: str diff <- dev.compare_config();
    dev.commit_config("automated rollout", true);
    dev.close();
    $ret Ok(diff);
}
```

---

# 7. SUPPLEMENTAL REFERENCE: ERROR TAXONOMY, OWNERSHIP, EDGE CASES, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::paramiko`, `netmiko`, `napalm`, `nornir`)

## 1. Error Taxonomy (`NetAutoError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `NetAutoError` -> `@error_band("E7330..E7349")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E7330..E7349")
$enum: NetAutoError : u16 {
    AuthFailed           = 7330,   # SSH password/pubkey/keyboard-interactive authentication failed
    HostKeyMismatch      = 7331,   # RejectPolicy triggered: server key absent or changed in known_hosts
    ChannelClosed        = 7332,   # Remote closed SSH/NETCONF channel mid-command
    ReadTimeout          = 7333,   # Netmiko/Scrapli prompt regex not seen within read_timeout_secs
    EnableModeFailed     = 7334,   # Privilege escalation (enable secret) rejected
    CommitFailed         = 7335,   # NAPALM/NETCONF candidate commit failed; rollback attempted
    NetconfRpcError      = 7336,   # <rpc-error> returned by NETCONF server
    SftpError            = 7337,   # SFTP ENOENT / EACCES / transfer checksum mismatch
    TextFsmParseError    = 7338    # Template syntax invalid or FSM EOF without record
}
```

## 2. Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Lifecycle | Thread-Safety | Complexity / Notes |
| :--- | :--- | :--- | :--- |
| `SSHClient` / `SSHTransport` | Owns TCP socket + encrypted SSH session; sends `SSH_MSG_DISCONNECT` on `$drop` | `SSHTransport` multiplexes channels across threads; single `SSHChannel` is `&mut self` | KEX O(1); stream O(len) |
| `ParamikoPKey` | Private key material in `Zeroizing` memory; wiped on `$drop` | `Send + Sync` (immutable) | Ed25519/ECDSA/RSA signing |
| `BaseConnection` / `NetworkDriver` | Owns persistent CLI/NETCONF session + candidate lock | `&mut self` per device connection | `NornirRunner` runs 1 `$routine` per host |
| `NornirRunner` | Fan-out worker pool over `NornirInventory` | Collects per-host `NornirResult` into `AggregatedResult` | O(hosts / num_workers) |

## 3. Edge Cases & Normative Behaviors

| Case | Required Behavior |
| :--- | :--- |
| Default `MissingHostKeyPolicy` | `RejectPolicy` (strict MITM protection); `AutoAddPolicy` emits `$warn` |
| Netmiko `send_command` pagination | Automatically disables terminal paging (`terminal length 0` / `set cli screen-length 0`) on connect |
| `commit_config` failure | Automatically invokes `rollback()` / `discard_config()` and returns `Err(CommitFailed)` |
| `NornirRunner` partial host failure | Records `failed = true` in `AggregatedResult[host]` and continues remaining hosts |
| `SSHAgent` when `SSH_AUTH_SOCK` unset | Returns empty key list (does not panic) |

## 4. Cross-Language Equivalence Map

| Concept | Vetra (`$std::paramiko`, `netmiko`, `napalm`, `nornir`) | C (`libssh2`) | C++ | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| SSH2 / SFTP | `SSHClient`, `SFTPClient` | `libssh2_session` / `sftp` | `libssh` | `paramiko` | `russh` / `ssh2` | `Apache MINA SSHD` / `JSch` |
| Device CLI | `ConnectHandler`, `ScrapliDriver` | N/A | N/A | `netmiko` / `scrapli` | `rexpect` | `ExpectJ` |
| Vendor-neutral config | `NetworkDriver`, `NAPALM` | `libnetconf2` | `libyang-cpp` | `napalm` / `ncclient` | `netconf-rs` | `ncclient4j` |
| Fleet runner | `NornirRunner` | N/A | N/A | `nornir` | `rayon` + `russh` | `ExecutorService` |

## 5. Platform Notes & Test / Benchmark Guidance

- **SSH Config & Agent**: Reads `~/.ssh/config` (`ProxyJump`, `IdentityFile`) and `SSH_AUTH_SOCK` on POSIX or Pageant/OpenSSH named pipe on Windows.

```vetra
$test: "textfsm_and_ipnetwork_parsing" {
    $var: IpNetwork net <- IpNetwork::parse("10.20.0.0/16")?;
    assert_true(net.contains("10.20.42.1"));
    assert_false(net.contains("10.21.0.1"));
}

$bench: "textfsm_parse_1000_cli_lines" {
    $var: TextFsmTemplate tpl <- TextFsmTemplate::from_str("Value IFACE (\\S+)\nStart\n  ^${IFACE} is up -> Record\n")?;
    $var: $list[$dict[str, str]] _ <- tpl.parse_text("Eth1/1 is up\nEth1/2 is up\n");
}
```

