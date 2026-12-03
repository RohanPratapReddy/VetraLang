# STANDARD LIBRARY MAPPING

- **NOTE**: Status **DESIGN**. Decision JD-13. Coverage figures were computed by script from [`../../../../std/ledger/java.tsv`](../../../../std/ledger/java.tsv) and `java_libraries.tsv` on 2026-12-03 (the ledger is maintained by others and was only read).

## 1. How a platform member resolves

The class-file reader sees only symbolic references into `java.*`. Each referenced member must have exactly one row in the **mapping table**, a `.vcf` file of the engine with the columns `class | member | descriptor | kind | target | exceptions | capability | since | tests`.

| `kind` | Meaning | Word form |
| :--- | :--- | :--- |
| `operation` | one or a few VBF operations (for example `Math.sqrt`, `Integer.bitCount`) | the operation words of file 19 |
| `library` | a Java-visible method implemented in Vetra (`.vtra`) and linked into the module | `$call` `0x20_030000_0001009B` with a `0x84` entity operand |
| `runtime` | a `frt_java_*` import | `$call` with a `0x83` import operand |
| `constant` | evaluated at translation | constant operand |
| `refused` | with the diagnostic to emit | - |

Rules: a referenced member without a row is `ERR_TRANSLATE_JAVA_LIBRARY_MEMBER_UNMAPPED` naming it; there is no fallback to another implementation; only reachable members are linked; library classes keep Java object layout and may be subclassed where Java allows it (`Thread`, `Exception`, abstract collections), so their virtual slots are part of the table.

Platform class files and sources of a JDK are not translated into user modules (OQ-J03). The "vendored closed core-library subset" of engine Section 26.4 is therefore read as the subset of Java-visible types that the engine ships as Vetra code.

## 2. Ledger state

| Measure | Value |
| :--- | :--- |
| rows | 53,993 |
| `built` / `subset` / `stub` | 26 / 19 / 1 |
| `unmapped` / `out_of_scope` | 25,783 / 28,164 |
| `java.base` | 20,059 rows: 16 built, 13 subset, 1 stub, 16,219 unmapped, 3,810 out of scope |
| `java.desktop` | 24,357 rows, 22,718 out of scope |
| third party (`java_libraries.tsv`) | 78 rows, all unmapped |
| out-of-scope rules | GUI toolkit 22,143; reflection 4,315; dynamic evaluation 960; service providers 454; remote objects 247; class loading 45 |

In other words: **almost none of the platform surface exists**. A translator without it can lower only programs that use nothing but what Section 4 wave 1 provides.

## 3. Conflicts between the ledger and the lowering

| Packages | Ledger | Needed by the lowering |
| :--- | :--- | :--- |
| `java.lang.invoke` (364) | out of scope | `LambdaMetafactory`, `StringConcatFactory` shapes (translation time only), `VarHandle`, `MethodHandle` constants |
| `java.lang.runtime` (27) | partly | `ObjectMethods`, `SwitchBootstraps`, `ExactConversionsSupport` (translation time) |
| `java.lang.reflect` (380) | out of scope | `Array` creation with a constant component; the rest stays refused |
| `java.lang.constant` (192) | out of scope | `EnumDesc`, `ClassDesc` as constants of pattern switches |
| `java.lang.foreign` (372) | out of scope | the static subset of file 12 |
| `java.lang.annotation` (47) | out of scope | annotation types must exist as types |

Translation-time recognition needs no run-time implementation, but `VarHandle` and `java.lang.foreign` do. Default: keep the ledger as it is and treat these as `refused` until the owner moves them into scope (OQ-J08).

## 4. Waves

| Wave | Content | Enables |
| :-: | :--- | :--- |
| 1 | `Object`, `String`, `StringBuilder`, boxes, `Math`, `StrictMath`, `System` (output streams, `arraycopy`, `nanoTime`, `exit`), core throwables, `Objects`, `Arrays`, `Record`, `Enum`, `Iterable` | worked examples, compute kernels |
| 2 | `java.util` collections (`ArrayList`, `HashMap`, `LinkedHashMap`, `TreeMap`, `ArrayDeque`, `PriorityQueue`, `Optional`, `Random`, `Collections`), `java.util.function`, `java.util.stream` | most application logic |
| 3 | `Thread`, monitors, `java.util.concurrent` with `atomic` and `locks` (1,360 rows), `lang.ref` | concurrent programs |
| 4 | `java.io`, `java.nio`, `java.nio.file` under capabilities, charsets | file programs |
| 5 | `java.math`, `java.time` (911), `java.text` (596), `java.util.regex` (86) | business logic |
| 6 | `java.net`, `java.net.http`, `java.security`, TLS through Vetra's own libraries | network programs |
| not planned | `java.desktop` GUI, `java.rmi`, `java.scripting`, `java.compiler`, `java.instrument`, management and JNDI | refused |
| unscheduled | `java.sql`, `java.xml`, `java.logging`, `java.prefs` | on demand |

## 5. Behaviour fidelity

| Area | Rule |
| :--- | :--- |
| specified behaviour | follow the API specification exactly (exceptions, ordering, formatting) |
| unspecified but relied upon | reproduce the reference JDK's observable choice where cheap: `HashMap` iteration order (same hash spreading and resize rule), record `toString`, `Random` (specified), default `Object.toString` shape |
| capabilities | every member that touches the file system, network, environment, clock or processes carries a capability; the unit must grant it |
| `System.getProperty` | a fixed table (`line.separator`, `file.separator`, `java.version` = dialect, `os.name` from the target); others return null |
| locale, time zones | `Locale.ROOT` and `en_US` built in; time zone rules from a vendored, hash-pinned table |
| default locale and charset | `en_US`, UTF-8: independent of the build host |
| randomness | `SecureRandom` uses the Vetra random capability |
| preview and incubator APIs | refused |
| deprecated-for-removal | `SecurityManager` absent behaviour; finalization absent |

## 6. Third-party libraries

A vendored JAR is lowered like any class set: it works only if every reachable instruction and member is inside the subset. Frameworks that depend on reflection, annotation scanning, dynamic proxies, bytecode generation or service loading (dependency injection containers, object mappers, ORM, test runners and mocking libraries in their usual configurations) cannot be lowered; code generators that run at compile time (processors) must be pre-run and their output vendored. The report of a failed translation lists every offending member with its JAR.
