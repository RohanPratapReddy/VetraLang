# build vndi: progress

Folder: vetra/vdk/vre/vlib/vndi (foundation, providers, session, vpi). Commits on staging: 83b23b74, 8670a833, d1e2be23, 7a515714, d5a53298, 89735155, then layering and d86c9c73.
Status words: written (code exists, not tested), partial, absent. "written" never means verified.

## Verification state
- Checked with the private compiler: foundation.vtra up to and including typed records and service references. Runtime probe passed for the 83b23b74 content only (digest, two RFC 8032 signature vectors, names, urls, addresses, policy, grant).
- NOT compiler checked: foundation from credentials to the end, all of providers.vtra, session.vtra, vpi.vtra (including the ldap client, command surface, registry table, manifests). Reason: after the out of memory incident every check must run under `ulimit -v 3000000`; the compiler reserves 8 GiB + 4 GiB of address space and exits "cannot map the arena". Only brace and parenthesis balance, duplicate names and undefined vndi_ names were checked by text tools. Expect type errors.
- No tests were run for providers or sessions.

## Ledger rows (R = VNDI-R)
R001 written composite_name
R002 written compound_name, name_syntax
R003 written distinguished_name, relative_name
R004 written name_parser, vndi_compose, vndi_name_in_namespace
R005 written naming_url
R006 written vndi_resolve_url
R007 written vndi_check_component_bytes (ascii only)
R008 written open_session
R009 written open_session
R010 written naming_session close, vndi_session_alive
R011 written provider_value, lookup_result
R012 written vndi_lookup .. vndi_bind_link
R013 written expectation, binding_version
R014 written vndi_locate
R015 written vndi_list_bindings, vndi_cursor_open
R016 written session state cell (relies on the single threaded cooperative runtime)
R017 written naming_config::from_text (from_runtime fails closed)
R018 written naming_config
R019 written naming_policy
R020 written naming_config::layered
R021 partial credential (wiped by explicit discard)
R022 written attribute_set, vndi_select_attributes
R023 written vndi_apply_changes
R024 written filter
R025 partial vndi_search (cross_mounts, follow_links, alias modes refused)
R026 partial directory_schema (enforced on memory and local only)
R027 written record_codec
R028 written schema_table, vndi_record_verify
R029 written record_codec, vndi_lookup_as, vndi_bind_as
R030 written service_reference
R031 written vndi_record_verify
R032 written operation_options
R033 partial call_budget (no partial page on deadline in memory search)
R034 written vndi_read_once, vndi_commit
R035 partial read_consistency (revalidate not distinct)
R036 partial cache (grant digest in key; no authenticated principal exists)
R037 partial cache (no single flight)
R038 written vndi_enter
R039 partial watch, vndi_watch_next (pull instead of channel)
R040 partial memory and local only
R041 written vndi_watch_next
R042 partial mount table (restriction acts through the grant)
R043 written vndi_resolve
R044 partial search never crosses mounts
R045 partial vndi_resolve_url
R046 partial referral values only; nothing follows
R047 written vndi_describe
R048 written providers dispatch and session
R049 partial
R050 absent broker messages and channel (only the signed manifest exists)
R051 partial memory_store (slots reused; string storage not reclaimed)
R052 partial registry_table with zones, leases, ownership, limits; no host transport, scheme refuses to connect
R053 partial file provider (no watch, no schema enforcement)
R054 written dns provider (udp only; truncated answers refused; no list)
R055 partial ldap anonymous read only over cleartext allowance; ldaps, writes, pooling absent
R056 partial implicit paged results only; unknown critical response control fails
R057 partial extended_request values only
R058 partial anonymous only; every other mechanism refused
R059 written vndi_ldap_consume
R060 written vndi_discover_endpoints
R061 written by construction
R062 written imports are vndi files only
R063 written naming_policy, open_session, vndi_mount_connection
R064 written no verification switch exists; tls protocols fail closed
R065 partial bounded decoders for what exists
R066 partial naming_grant (no bridge exists)
R067 partial privilege level and zone rule
R068 partial
R069 written vndi_error
R070 written vndi_from_library_status, vndi_from_protocol_result
R071 partial naming_fault
R072 partial vndi_command (no bind, rebind, watch, schema, cache, policy show, doctor, json; ldif import only)
R073 partial codes raised on the paths that exist
R074 partial exit codes 0 1 2 124
R075 written no secret flags, import needs --yes, arguments fill filter values only
R076 partial counters (simplified series names, no histograms or gauges)
R077 absent spans (trace_context value only)
R078 written vndi_audit, drain_audit, vndi_audit_chain_holds
R079 partial redact_names, filter shape, escaped text
R080 written vndi_health (no probe)
R081 partial unsupported is always refused
R082 absent conformance kit
R083 absent security corpus
R084 partial virtual clock only
R085 written no execution path
R086 written vndi_os_call allow list
R087 written
R088 written
R089 partial linked providers only
R090 written
R091 written
R092 written (dependency closure not machine checked)
R093 absent runtime duty, outside this library
R094 written codecs, signer, secret source
R095 written vndi_manifest_accept
R096 written a mount cannot name socket, image or signer (no broker mounts)
R097 absent peer verification
R098 written no registration call
R099 written
R100 partial (VC-04)
R101 written composite_name::from_untrusted
R102 partial listing names and attribute bytes are plain values
R103 written untrusted_url::accept
R104 partial (VC-04)
R105 written recorded limit (VC-15)
R106 written
R107 written vndi_canonical_host, vndi_parse_address
R108 written vndi_address_permitted
R109 partial datagram connects to the checked address; no tls
R110 written
R111 partial
R112 written no secret is sent anywhere
R113 partial fails closed, no tls facility
R114 written dns provenance unauthenticated, records never decoded from it
R115 written vndi_needs_signature, vndi_verify_record
R116 written
R117 written by refusing all non ascii names
R118 written
R119 written limits table
R120 written
R121 partial (no ldap wire)
R122 written vndi_dns_parse
R123 written cache holds unsigned dns data and negatives only
R124 written
R125 partial no service side writer exists
R126 written quarantine
R127 absent synchronization
R128 partial
R129 written vndi_verify_statement
R130 written
R131 written
R132 written
R133 written encrypted mounts refused (no authenticated encryption)
R134 written record_signer hook
R135 written
R136 written
R137 written vndi_quarantine_release
R138 partial no key ids; list reread on use after sixty seconds; watches unaffected
R139 partial ldif and zone to pending set; no yaml binding import
R140 written vndi_parse_ldif
R141 written vndi_parse_zone
R142 written vndi_yaml_parse
R143 written
R144 written

## Decisions and deviations
- Few large files override the nesting habit (owner demand).
- ASCII only names (VC-16). Free async functions instead of async methods and traits (VC-01); closed dispatch (VC-06); record_codec value instead of naming_record trait (VC-02, VC-03).
- open_session takes a session_environment (policy, signer, secret source, clock) beside config and grant.
- expectation::unconditional instead of the type keyword.
- Signature verification (SHA-512, Ed25519) is inside vndi; signing only through the program's hook; no private keys.
- No tls, no authenticated encryption, no key store, no runtime capability set: ldaps, registry transport, encrypted protection, from_runtime, authenticated binds and remote writes fail closed.
- Signed mounts refuse rename. Search refuses cross mounts, link following and alias dereference.
- Record signature lifetime thirty days; sequence is the writer's clock in nanoseconds.
- Host call gate: fixed system call allow list; no process creation.
- Watches are pulled with vndi_watch_next.

## Unverified assumptions
- `$async $fn` generic with brackets, `$list[$list[uint8]]`, module level `$var: ptr`, functions returning `&mut`, zero filled heap structs then assigned from a blank value.
- Linux x86_64 layouts: fstat words, linux_dirent64, open_how, sockaddr, pollfd.
- File provider and dns transport never executed.

## Remaining work in order
1. Compile and fix (needs a memory limit the compiler can start under).
2. Directory protocol: tls and StartTLS, authenticated binds, writes, sort and sync controls, extended operations.
3. Registry socket transport and peer identity; broker message channel.
4. Remaining commands, spans, histograms, single flight, file watches, conformance kit and security corpus.
- The directory record layout uses attributes vetra_record_schema ("number.version"), vetra_record, vetra_record_statement, vetra_record_signature (the last two are an addition of this implementation).
- Descriptor features report only what is built (file has no watch; ldap is read only).
- Manifest and revocation list encodings are defined by this implementation (container plus trailing 64 byte signature).
