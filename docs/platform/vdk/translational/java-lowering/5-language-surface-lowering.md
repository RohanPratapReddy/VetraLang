# JAVA LANGUAGE SURFACE: CONSTRUCT BY CONSTRUCT

- **NOTE**: Status **DESIGN**. The surface is JLS, Java SE 27. Because the input of the lowering is the class file (JD-01), each row states the construct, the shape `javac` gives it and the lowering. **State**: `Y` lowered; `S` lowered with the stated restriction; `R` refused; `-` no run-time form.
- **NOTE**: the shapes are those of current `javac`; the lowering never **depends** on a shape for correctness (any verified bytecode lowers by file 6). Shapes matter only for recovery records and for the allow-listed bootstraps.
- **NOTE (words)**: the lowering of every construct is the unified 64-bit words of its instructions ([`6-bytecode-instruction-mapping.md`](6-bytecode-instruction-mapping.md) lists the head words per instruction; [`19-unified-64-bit-words.md`](19-unified-64-bit-words.md) defines them).

## 1. Lexical structure (JLS 3)

| Construct | Class-file shape | Lowering | State |
| :--- | :--- | :--- | :-: |
| Unicode source, `\uXXXX` | resolved by `javac` | none | - |
| identifiers, keywords, contextual keywords, `_` unnamed | names or nothing | DCVBF names only | - |
| comments, documentation comments (including Markdown `///`) | none | DCVBF comment records (from source) | - |
| integer, long, float, double (decimal, hex, octal, binary, underscores, hex float) | constants | `iconst.*`, `fconst` | Y |
| boolean, `char`, `null` literals | constants | `i32` 0 or 1, code unit, `zero` pointer | Y |
| string literals, text blocks | `String` constant after escape and indentation processing | interned literal (file 7) | Y |
| string templates | withdrawn from the language before SE 23 | - | R |

## 2. Types, values, variables, conversions (JLS 4, 5)

| Construct | Lowering | State |
| :--- | :--- | :-: |
| eight primitive types | file 7 Section 1 | Y |
| class, interface, array and type variable references; `null` type | pointers; erased | Y |
| parameterized types, wildcards, raw types, intersection bounds | erased; `checkcast` where `javac` inserts it | Y |
| `var` for locals and lambda parameters | no trace | - |
| widening and narrowing primitive conversions | file 6 conversion rows | Y |
| boxing and unboxing | calls to `valueOf` and `xxxValue` (file 7 Section 7) | Y |
| string conversion | concatenation bootstrap or `String.valueOf` | Y |
| unchecked conversion, heap pollution | preserved: failure appears at the inserted `checkcast` | Y |
| definite assignment (JLS 16) | enforced by `javac`; the verifier re-proves initialization before use | - |
| `final` and effectively final locals | no trace | - |
| default field and element values | zero memory from `frt_java_new` | Y |

## 3. Names, packages, modules (JLS 6, 7)

| Construct | Lowering | State |
| :--- | :--- | :-: |
| packages, single-type, on-demand and static imports | resolved by `javac` | - |
| module import declarations (`import module M;`) | resolved by `javac` | - |
| access modifiers | checked at translation (file 4 Section 3.3) | - |
| compilation units: ordinary, modular, compact | compact units become a final top-level class with an instance `main` | Y |
| module declarations | file 11 Section 6 | S |

## 4. Classes (JLS 8)

| Construct | Class-file shape | Lowering | State |
| :--- | :--- | :--- | :-: |
| top level, member, local, anonymous classes | separate classes; nest attributes | ordinary classes | Y |
| inner (non-static) classes | synthetic outer reference field, null check on creation | ordinary field and `Objects.requireNonNull` | Y |
| captured local variables | synthetic final fields and constructor parameters | ordinary | Y |
| type parameters, generic classes and methods | erasure, `Signature` | file 7 Section 6 | Y |
| `extends`, `implements`, `abstract`, `final` | flags and hierarchy | layouts and tables | Y |
| `sealed`, `non-sealed`, `permits` | `PermittedSubclasses` | validated; exhaustive dispatch | Y |
| instance and static fields, initializers | fields, `<init>`, `<clinit>`, `ConstantValue` | files 4 and 7 | Y |
| `volatile`, `transient` fields | flags | volatile: file 10; transient has no effect without serialization | Y |
| methods: instance, static, `abstract`, `final`, varargs | ordinary methods; varargs is a call-site array | ordinary | Y |
| `synchronized` methods | `ACC_SYNCHRONIZED` | wrapper region, file 10 Section 6 | Y |
| `native` methods | `ACC_NATIVE` | file 12 | S |
| `strictfp` | redundant | all floating point strict | - |
| overriding, hiding, covariant returns | bridge methods | bridges are ordinary methods | Y |
| overloading | resolved statically | - | - |
| constructors, `this(...)`, `super(...)`, flexible constructor bodies (statements before the call) | `<init>` | bytecode order kept | Y |
| instance and static initializer blocks | inlined into `<init>` and `<clinit>` | ordinary | Y |
| enum classes, enum bodies, constant-specific classes | final fields, `values`, `valueOf`, `$VALUES` | ordinary; `values` clones the array; `valueOf(String)` is a closed table lookup (not reflection) | Y |
| record classes, compact canonical constructors, accessor methods, local records | `Record` attribute, `ObjectMethods.bootstrap` | file 11 Section 7 | Y |

## 5. Interfaces and annotations (JLS 9)

| Construct | Lowering | State |
| :--- | :--- | :-: |
| abstract, `default`, `static`, `private` interface methods | interface slots or direct calls | Y |
| interface fields (constants and initialized) | interface statics with a guard when not constant | Y |
| generic and functional interfaces, `@FunctionalInterface` | ordinary; annotation has no effect | Y |
| annotation interfaces, annotation uses, meta-annotations, repeatable, type annotations | attributes; DCVBF only; reading them at run time refused | - / R |
| `@Override`, `@Deprecated`, `@SafeVarargs`, `@SuppressWarnings` | compile time only | - |

## 6. Arrays (JLS 10)

Creation with dimensions and with initializers (`newarray`, `anewarray`, `multianewarray` plus element stores), access, `length`, covariance with store checks, `clone` (shallow copy), array class identity: file 7 Section 9. State Y.

## 7. Exceptions (JLS 11)

Checked and unchecked classification is compile time only. All throw and handle forms: file 8. State Y (restrictions of file 1 Section 4).

## 8. Blocks and statements (JLS 14)

| Statement | Shape | Lowering | State |
| :--- | :--- | :--- | :-: |
| block, empty, local variable and local type declarations, expression statements | straight code | ordinary | Y |
| labelled statement, `break`, `continue` (labelled or not), `return`, `yield` | `goto`, `*return` | edges | Y |
| `if`, `if else`, `while`, `do`, basic `for` | conditional branches | block graph | Y |
| enhanced `for` over arrays | indexed loop with a copy of the array reference | ordinary | Y |
| enhanced `for` over `Iterable` | `iterator`, `hasNext`, `next` | interface calls | Y |
| `switch` statement and expression on integral types and boxes | `tableswitch` or `lookupswitch` | `switch` terminator | Y |
| `switch` on `String` | `hashCode` switch, `equals`, second switch | ordinary | Y |
| `switch` on enum constants (non-pattern) | synthetic `$SwitchMap$` array class initialized with `NoSuchFieldError` handlers | ordinary; no special case | Y |
| pattern `switch`, record patterns, `case null`, `when` guards | `SwitchBootstraps` call sites plus loop | file 11 Section 8 | Y |
| exhaustive `switch` without a matching label at run time | `throw new MatchException(...)` | ordinary | Y |
| `throw` | `athrow` | file 8 | Y |
| `try`, `catch`, multi-catch, `finally` | exception table, duplicated `finally` code | file 8 | Y |
| try-with-resources | explicit `close` calls and `addSuppressed` | ordinary (the engine's `$defer` note is satisfied by the bytecode itself) | Y |
| `synchronized` statement | `monitorenter`, `monitorexit`, `any` handler | file 10 | Y |
| `assert` | guarded by the synthetic `$assertionsDisabled` set from `desiredAssertionStatus()` | `desiredAssertionStatus` is a build constant from `$assertions` (default: enabled in `$dev`, disabled in `$release`); the guard folds | Y |

## 9. Patterns (JLS 14.30)

| Construct | Lowering | State |
| :--- | :--- | :-: |
| type patterns in `instanceof`, flow-scoped bindings | `instanceof` plus `checkcast` | Y |
| record patterns, nested patterns, including components of primitive type matched exactly | accessor calls inside handlers that convert any throwable to `MatchException` | Y |
| unnamed patterns `_` and unnamed variables | fewer stores | Y |
| primitive types in patterns, `instanceof` and `switch` (preview in SE 27) | calls to `java.lang.runtime.ExactConversionsSupport` | R unless `$preview`; then S |

## 10. Expressions (JLS 15)

| Expression | Lowering | State |
| :--- | :--- | :-: |
| evaluation order: left to right, operands before operation | fixed by bytecode order | Y |
| literals, names, `this`, qualified `this`, parentheses | values | Y |
| class literals `C.class`, `int.class`, `void.class`, array literals of classes | mirrors (file 11 Section 4); primitive mirrors are `getstatic Integer.TYPE` style | Y |
| instance creation, qualified creation, anonymous classes, diamond | `new`, `dup`, `invokespecial` | Y |
| array creation and access | file 7 Section 9 | Y |
| field access, `super.field` | field operations | Y |
| method invocation: static, virtual, `super.m()`, interface `I.super.m()`, signature-polymorphic | files 6 and 11 | Y / S |
| postfix and prefix `++` `--`, unary `+ - ~ !` | arithmetic | Y |
| casts: primitive, reference, intersection | conversions, `checkcast` | Y |
| `* / %`, `+ -`, shifts | file 7 Section 2 (wrap, division checks, masked shifts) | Y |
| string `+` | `StringConcatFactory` or `StringBuilder` calls | Y |
| relational, equality (numeric, boolean, reference), `instanceof` | compare and branch | Y |
| `&`, `^`, `\|` on integers and booleans | bit operations | Y |
| `&&`, `\|\|`, `?:` (numeric, boolean, reference with its promotion rules) | branches | Y |
| assignment and compound assignment (with implicit narrowing, array-before-index order) | bytecode order | Y |
| lambda expressions | synthetic method plus `LambdaMetafactory` (file 11 Section 3) | Y |
| method references (static, bound, unbound, constructor, array constructor, `super::m`) | method handle constant in the bootstrap, or a synthetic lambda method (file 11 Section 3) | Y |
| `switch` expressions | as statements with values on the stack | Y |
| constant expressions | folded by `javac` | - |

## 11. Execution (JLS 12), binary compatibility (JLS 13), threads (JLS 17)

Execution: file 4. Binary compatibility rules only matter when class files from different builds are mixed: the closed-world link of file 4 checks the whole set, so an incompatible mix is a translation error. Threads and memory model: file 10.

## 12. Features of the platform that look like language features

| Feature | Treatment |
| :--- | :--- |
| serialization (`Serializable`, `Externalizable`, `readResolve`) | the interfaces may be implemented; `ObjectInputStream`, `ObjectOutputStream` refused (PGX-10) |
| `java.lang.Object` methods | `equals`, `hashCode`, `toString`, `getClass` (restricted), `clone`, `wait`, `notify`, `notifyAll` provided by runtime support |
| preview APIs and incubator modules (SE 27: structured concurrency, lazy constants, PEM encodings, Vector API) | refused |
