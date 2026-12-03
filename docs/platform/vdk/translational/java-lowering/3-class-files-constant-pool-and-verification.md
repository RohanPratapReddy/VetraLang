# CLASS FILES, CONSTANT POOL, VERIFICATION AND STACK ELIMINATION

- **NOTE**: Status **DESIGN**. References are to the JVMS, Java SE 27.

## 1. Class file acceptance (JVMS 4.1)

| Check | Rule |
| :--- | :--- |
| magic | `CAFEBABE` |
| version | `45 <= major <= 71` is the JVMS range; the engine accepts `52 <= major <= major(dialect)`, where `major(N) = N + 44` |
| minor | for major 56 or above the minor is 0 or 65535; 65535 means preview features: accepted only when major equals `major(dialect)` and `$preview <- allow` |
| trailing bytes, truncation | refused |
| `ACC_SUPER` | treated as set |
| `this_class`, `super_class` | valid `Class` entries; only `java/lang/Object` has no superclass; `ACC_MODULE` files are handled as module declarations |

## 2. Constant pool (JVMS 4.4)

Entries are parsed into a typed table; every index used anywhere is checked for range and tag. The pool never reaches VBF: each use is translated. In the 64-bit word run a constant becomes a row of the VBF constant pool referenced by a constant operand word (never a raw immediate), and a class, field owner or method becomes a `0x84` entity word ([`19-unified-64-bit-words.md`](19-unified-64-bit-words.md) Section 6).

| Tag | Constant | Used by | Lowered to |
| :-: | :--- | :--- | :--- |
| 1 | `Utf8` (modified UTF-8) | names, descriptors, string contents | decoded to UTF-16 code units; the null character is two bytes `C0 80`, supplementary characters are surrogate pairs; malformed sequences refused |
| 3 | `Integer` | `ldc`, `ConstantValue` | `iconst.32` |
| 4 | `Float` | `ldc` | `fconst` `f32`, bit pattern preserved (NaN payloads kept) |
| 5 | `Long` (two slots) | `ldc2_w` | `iconst.64` |
| 6 | `Double` (two slots) | `ldc2_w` | `fconst` `f64` |
| 7 | `Class` | `ldc`, `new`, `checkcast`, member refs | a class record reference; `ldc` yields the class mirror object (file 11 Section 4) |
| 8 | `String` | `ldc` | an interned `String` object obtained from a lazily filled global literal slot (file 7 Section 8) |
| 9 | `Fieldref` | field instructions | resolved field: owner, offset index in the layout, type |
| 10 | `Methodref` | `invokevirtual`, `invokespecial`, `invokestatic` | resolved method entity or vtable slot |
| 11 | `InterfaceMethodref` | `invokeinterface`, static and private interface calls | resolved method entity or interface slot |
| 12 | `NameAndType` | refs, dynamic | consumed by resolution |
| 15 | `MethodHandle` (kinds 1 to 9) | bootstraps, `ldc` | a static handle descriptor (file 11 Section 3) |
| 16 | `MethodType` | bootstraps, `ldc` | a static method type constant |
| 17 | `Dynamic` | `ldc`, bootstrap arguments | evaluated by the closed bootstrap list (file 11 Section 2) into a constant or a lazily filled global |
| 18 | `InvokeDynamic` | `invokedynamic` | a statically linked call site |
| 19 | `Module` | module attributes | module graph |
| 20 | `Package` | module attributes | module graph |

## 3. Attributes (JVMS 4.7, the 30 predefined)

| Attribute | Use |
| :--- | :--- |
| `ConstantValue` | static field initial value, applied in preparation (data initialized) |
| `Code` | bodies; `max_stack`, `max_locals`, exception table, nested attributes |
| `StackMapTable` | verification and SSA construction; required for major 50 or above |
| `BootstrapMethods` | dynamic call sites and constants |
| `Exceptions` | recorded in `RFRC` (checked exceptions have no run-time effect) |
| `InnerClasses`, `EnclosingMethod`, `NestHost`, `NestMembers` | nest-based access checks, simple names for class facts |
| `Record` | record component list for accessors and `ObjectMethods` |
| `PermittedSubclasses` | sealed hierarchy validation and exhaustive dispatch |
| `Signature`, `LocalVariableTypeTable` | generic signatures: DCVBF only |
| `SourceFile`, `LineNumberTable`, `LocalVariableTable`, `MethodParameters` | source maps and names (file 14) |
| `SourceDebugExtension` | ignored |
| `Synthetic`, `Deprecated` | flags; `Deprecated` produces no behaviour |
| `Module`, `ModulePackages`, `ModuleMainClass` | module graph and entry point |
| `AnnotationDefault`, the four `Runtime*Annotations` and `*ParameterAnnotations`, the two `*TypeAnnotations` | DCVBF only (annotations have no run-time effect without reflection) |
| unknown attribute | ignored, as the JVMS requires; never trusted |

## 4. Descriptors and access flags

Field descriptors `B C D F I J L<name>; S Z [` and method descriptors `(...)R` are parsed strictly; at most 255 parameter slots, at most 255 array dimensions. Access flags are checked for the legal combinations of JVMS 4.1, 4.5 and 4.6; illegal combinations are `ERR_TRANSLATE_JAVA_CLASS_FILE_MALFORMED`. `ACC_BRIDGE`, `ACC_SYNTHETIC` and `ACC_MANDATED` members are lowered like others (synthetics may be dropped when unreachable). `ACC_SYNCHRONIZED`, `ACC_VARARGS`, `ACC_NATIVE`, `ACC_ABSTRACT` and `ACC_STRICT` (majors 46 to 60; no effect since all floating point is strict) are handled as in files 8, 10 and 12.

## 5. Verification

The engine verifies every method it lowers; the output is then verified again by the VBF verifier. Both are mandatory and cannot be disabled.

| Layer | Rule |
| :--- | :--- |
| format checking (JVMS 4.8) | as Sections 1 to 4 |
| static constraints (JVMS 4.9.1) | instruction boundaries, valid opcodes, operand ranges, branch targets on instruction starts, `tableswitch` and `lookupswitch` padding and ordering, local indices below `max_locals`, code length 1 to 65535 |
| structural constraints (JVMS 4.9.2) and type checking (JVMS 4.10.1) | verification **by type checking** with `StackMapTable`; there is no fallback to the older type-inference verifier, including for major 50 files |
| assignability | decided against the closed class set; an unknown class in an assignability question is `ERR_TRANSLATE_JAVA_CLASS_UNRESOLVED`, never assumed |
| uninitialized objects | `uninitializedThis` and `uninitialized(offset)` tracked; before `super(...)` or `this(...)` only stores to fields declared in the current class are allowed through `uninitializedThis` (flexible constructor bodies) |
| `jsr`, `jsr_w`, `ret` | cannot occur in accepted versions; `ERR_TRANSLATE_JAVA_LEGACY_INSTRUCTION` |
| monitors | structured locking is required: on every path a method releases exactly the monitors it entered, in reverse order; otherwise `ERR_TRANSLATE_JAVA_MONITOR_UNSTRUCTURED` (the JVMS permits an implementation to enforce this) |
| limits | VBF limits (`2^20` blocks, `2^22` values per function) cannot be exceeded by a legal method; module-wide limits give `ERR_TRANSLATE_JAVA_MODULE_LIMIT_EXCEEDED` |

A failure reports class, method descriptor, bytecode offset and the expected and found types.

## 6. From the operand stack to SSA

VBF has SSA values with block parameters; the operand stack and the local variable array disappear.

| Step | Rule |
| :--- | :--- |
| 1 basic blocks | leaders: offset 0, every branch target, every instruction after a branch, `return` or `athrow`, every `try` range start and end, every handler; a block is also split after each instruction that can throw inside a protected range |
| 2 abstract state | a vector of local slots plus the stack, each slot holding an SSA value and its verification type; category 2 values (`long`, `double`) are **one** SSA value occupying two JVM slots |
| 3 stack instructions | `pop`, `pop2`, `dup`, `dup_x1`, `dup_x2`, `dup2`, `dup2_x1`, `dup2_x2`, `swap` only permute the abstract stack; they emit nothing |
| 4 loads and stores | `*load`, `*store` rename; `iinc` emits `add.i` |
| 5 joins | a value that differs on two incoming edges and is used later becomes a block parameter; others are dropped (minimal pruned SSA, VBF 5 Section 6.3, rule `V10.09`); the writer orders parameters by the canonical key vector |
| 6 typing | `boolean`, `byte`, `char`, `short` are `int` on the stack (`i32`); narrowing happens at stores to fields and elements and at `i2b`, `i2c`, `i2s`; references are pointer values; `null` is `zero` of the pointer type |
| 7 verification-type to VBF-type | `int` to `i32`; `long` to `i64`; `float` to `f32`; `double` to `f64`; any reference to `ptr<obj, tier 2>` (pointee changed with `ptrcast` at each typed access) |
| 8 uninitialized | `new` defines the allocated pointer; `dup` shares it; `invokespecial <init>` calls the constructor; the verifier proves no other use |
| 9 handlers | file 8 Section 3 |
| 10 unreachable code | bytecode with no path from the entry is dropped (VBF requires every block reachable) |
