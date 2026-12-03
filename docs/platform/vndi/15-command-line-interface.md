# VNDI: COMMAND LINE INTERFACE

- **NOTE**: Status **DESIGN**. The command group `vetra naming` is not in [`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) (**R17-VNDI-18**). It follows that document's grammar and exit codes.
- **NOTE (normative security)**: an implementation of this file MUST satisfy NX2, NX4, IM1 to IM6, PI15 of [`21-execution-and-ingestion-security.md`](21-execution-and-ingestion-security.md); no option disables them.

## Table of Contents

1. [Grammar and Common Flags](#1-grammar-and-common-flags)
2. [Commands](#2-commands)
3. [Output](#3-output)
4. [Exit Codes](#4-exit-codes)
5. [Safety](#5-safety)
6. [Examples](#6-examples)
7. [Cross-Links](#7-cross-links)

---

# 1. Grammar and Common Flags

```text
vetra naming <command> [arguments] [flags]
```

| Flag | Meaning |
| :--- | :--- |
| `--config <file>` | additional configuration layer (restrict only) |
| `--url <naming url>` | operate on one url instead of the mount table (needs policy listing) |
| `--format text\|json` | output form, default `text` |
| `--deadline <duration>` | operation deadline |
| `--consistency cached\|revalidate\|authoritative` | default `authoritative` for the CLI |
| `--credential <id>` | credential identifier from policy |
| `--ask-password` | read a password from the terminal without echo |

The CLI runs with the grant that policy gives the tool image; it has no private bypass.

# 2. Commands

| Command | Arguments and flags | Action |
| :--- | :--- | :--- |
| `lookup` | `<name>`, `--link`, `--schema <number>` | print the bound value; records shown by field when the schema is known, otherwise number, version, size and digest |
| `list` | `<name>`, `--bindings`, `--recursive`, `--limit <n>` | list children |
| `attrs` | `<name>`, `--attr <id>` repeated, `--operational` | print attributes |
| `search` | `<base>`, `--filter <text>`, `--arg <value>` repeated, `--scope object\|one\|subtree`, `--limit`, `--page`, `--attr` | search; `--arg` fills template placeholders as values |
| `schema` | `<name>`, `--class <name>` | directory schema |
| `bind` | `<name>`, `--schema <number>`, `--from <yaml file>`, `--attr <id>=<value>` | bind a record encoded from the file against the frozen schema |
| `rebind` | as `bind`, plus `--expect <version>` or `--any` | one of the two is required |
| `unbind` | `<name>`, `--expect <version>` | remove a binding |
| `rename` | `<old> <new>` | rename inside one mount |
| `mkctx`, `rmctx` | `<name>`, `--recursive` (rmctx), `--dry-run` | create or destroy a context; recursive removal lists first and requires `--yes` |
| `link` | `<name> <target>` | create a link |
| `modify` | `<name>`, `--add`, `--replace`, `--remove` `<id>[=<value>]`, in order | modify attributes |
| `watch` | `<name>`, `--scope`, `--kinds`, `--count <n>` | stream events until interrupted |
| `mount list` | | effective mount table |
| `policy show` | | effective keys, ceilings and source layer of each |
| `policy check` | `<action> <url or name>` | explain allow or deny, without contacting anything |
| `provider list` | | descriptors and features |
| `cache stats`, `cache clear` | `--prefix` | of a running program through its diagnostics endpoint, where enabled |
| `import` | `<file>`, `--kind ldif\|zone\|yaml`, `--under <name>`, `--dry-run`, `--yes` | strict staged import (file 21 Section 7) |
| `quarantine` | `list`, `release <digest>` | inspect or release quarantined data (`administer`) |
| `doctor` | `--mount <prefix>` | configuration validation, then per mount: policy, resolve, connect, TLS, authentication, a root read; prints the first failing step |

# 3. Output

`text` is for people: one entry per line, control bytes escaped. `json` is one object per result or per event line with fields `status`, `code`, `name`, `kind`, `version`, `attributes` (values base64 unless the schema says text), `completeness`. The `json` form is the stable one.

# 4. Exit Codes

| Exit | Meaning |
| :-: | :--- |
| 0 | success, including `unbind` of an absent name |
| 1 | a naming fault (code printed); a partial result also exits 1 after printing what it has |
| 2 | bad command line (`ERR_CLI_BAD_FLAG`) |
| 124 | deadline expired |
| 128 + signal | terminated by signal; `watch` interrupted by the user |

# 5. Safety

| Rule | Statement |
| :--- | :--- |
| Q1 | no password or token on the command line or in environment variables; only key store identifiers or `--ask-password` |
| Q2 | secret attributes are printed as `<secret>` unless `--reveal` is given and the grant holds `read_secret`; the reveal is audited |
| Q3 | remote text is printed escaped so that it cannot control the terminal |
| Q4 | destructive recursive actions require `--yes` and support `--dry-run` |

# 6. Examples

```text
vetra naming list application --bindings
vetra naming search corporate/people --filter "(&(objectClass=person)(mail={0}))" --arg "$MAIL" --scope subtree --limit 20
vetra naming policy check lookup ldaps://directory.internal.example:636/
vetra naming doctor --mount corporate/people
```

# 7. Cross-Links

[`4-environment-and-configuration.md`](4-environment-and-configuration.md) · [`14-errors-and-status-codes.md`](14-errors-and-status-codes.md) · [`16-observability.md`](16-observability.md)
