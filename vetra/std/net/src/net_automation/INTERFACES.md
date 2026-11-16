# net_automation module: interfaces and conventions

Facade `../net_automation.vtra`, parts `common`, `ipnet`, `ssh`, `platform`, `session`. Import `$import: $sn::net_automation;` (compile with `--root sn=<vetra>/std/net/src --root sf=<vetra>/std/file/src`). Language level 1. Names are `na_*`, `NaNet`, `ERR_NETAUTO_*`, `NA_*`. `ipnet` builds on the net module (`../net/ip`, `../net/dns`); `session` parses NETCONF replies with `$sf::xml_html`.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, NetAutoError]` (7330 .. 7349) | status `int64`, `na_error_name` | payload enums and generics |
| `IpAddress` (u128), `IpNetwork`, `IpInterface` | `NaNet` (family, prefix, 16 bytes) | 128 bit integers, classes |
| `SshAlgorithmPolicy`, `SshHostKeyPolicyKind` | comma lists in `na_ssh_default_list` and `na_ssh_legacy_list`, `NA_HK_*` | lists and enums |
| `DevicePlatform`, NAPALM drivers | a text table in `platform.vtra`, `na_platform_field` | records |
| `net_device_config_transaction_fsm` | `na_tx_step` over `NA_TX_*` states and `NA_EV_*` events | `$stmac` |
| SSH, SFTP, Netmiko, NAPALM, NETCONF, Nornir clients | `na_ssh_connect`, `na_device_connect`, ... return `ERR_NETAUTO_CAPABILITY_MISSING` after checking the host and port | sockets and SSH transport |

No function in this module reads a file or the network.

Part `automation` (language level 9): generics, traits, closures, async and float64 models over in-memory transports; see GAPS.md.
