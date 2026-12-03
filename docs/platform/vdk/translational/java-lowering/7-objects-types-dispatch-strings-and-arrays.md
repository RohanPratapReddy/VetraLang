# OBJECTS, TYPES, DISPATCH, STRINGS, ARRAYS AND NUMERICS

- **NOTE**: Status **DESIGN**. Layouts below are chosen by the lowering; they are not observable by Java programs and are not an interchange format. Every operation named is encoded by the words of [`19-unified-64-bit-words.md`](19-unified-64-bit-words.md); class and layout types are `0x84` words, primitive types are `0x21` words.

## 1. Type mapping

| Java type | Value in SSA | Field or element storage | `D_32` type word (header zero) |
| :--- | :--- | :--- | :--- |
| `boolean` | `i32` (0 or 1) | `i8` | value `0x21_000000_40002000`, storage `0x21_000000_40000800` |
| `byte` | `i32` | `i8` | storage `0x21_000000_40000800` |
| `short` | `i32` | `i16` | storage `0x21_000000_40001000` |
| `char` | `i32` | `i16`, zero extended | storage `0x21_000000_50001000` (`uint16`) |
| `int` | `i32` | `i32` | `0x21_000000_40002000` |
| `long` | `i64` | `i64` | `0x21_000000_40004000` |
| `float` | `f32` | `f32` | `0x21_000000_60002000` |
| `double` | `f64` | `f64` | `0x21_000000_60004000` |
| `void` | none | none | `0x21_000000_00000000` |
| any reference | `ptr<obj, tier 2>` | pointer | the `0x84` class word of the static type |

## 2. Object layout

```text
object  = struct NOMINAL {
            klass : ptr<ClassRecord, rodata>        # field 0
            state : i64                             # field 1 of the header: lock, hash, collector bits
            <superclass fields, superclass first>
            <own fields>
          }
```

| Rule | Statement |
| :--- | :--- |
| header | 16 bytes on 64-bit targets; in the word listings the header is one field (index 0) of a nested struct, so the first declared field has index 1 |
| field order | per class: references first, then by decreasing size, ties by class file order; a subclass never reorders inherited fields |
| layout kind | `repr(C)` struct computed by the lowering, so the layout is the same on every target of the same pointer width and enters `TYPS` deterministically |
| `@Contended` and similar | ignored |
| size limit | a class whose layout exceeds the VBF type limits is refused (`ERR_TRANSLATE_JAVA_MODULE_LIMIT_EXCEEDED`) |
| padding | zero filled by allocation |
| `state` word | bits 1..0 lock state, bit 2 hashed, bits 33..3 identity hash, remaining bits owned by the collector or an inflated monitor index; only runtime support reads or writes it |

## 3. Arrays

```text
array_T = struct NOMINAL { header ; length : i32 ; pad : i32 ; elements : array(T, 0) }
```

| Rule | Statement |
| :--- | :--- |
| length | `0 .. 2^31 - 1`; a request whose byte size exceeds the arena limit throws `OutOfMemoryError` |
| creation | `frt_java_new` with the array class record and the count; negative count throws before the call |
| access | `IDX` (null test, length load, unsigned compare), `gep.field` to the trailing array, `gep.elem`, load or store |
| covariance | every `aastore` tests the value against the **run-time** component class; omitted only when the array's exact class is known (fresh allocation, or element class `final` and the static array type exact) |
| `clone` | new array of the same class record, element-wise copy (reference elements with barriers), never a raw `memcpy` of shared storage |
| `System.arraycopy` | library routine with the specified checks, overlap behaviour and partial-copy-before-`ArrayStoreException` behaviour |
| multidimensional | arrays of arrays |
| range check elimination | allowed only from a proof inside the lowering (loop induction with the guard `i < a.length`, constant index into a fresh array); the VBF verifier does not need it because the unchecked access was never guaranteed by a trap |

## 4. Class records

One read-only `DATA` blob with relocations per class, interface and array class (a global entity, `0x84` `KIND` 11):

| Field | Content |
| :--- | :--- |
| `id` | preorder number of the class in the superclass forest |
| `span` | number of classes in its subtree (including itself) |
| `flags` | interface, array, final, record, enum, has finalizer, has reference map |
| `size` | instance size in bytes (arrays: element size) |
| `super` | superclass record or null |
| `component` | component record for array classes |
| `iface_bits` | bitmap over interface numbers |
| `itables` | count, then sorted pairs (interface number, method table address) |
| `ref_map` | offsets of reference fields, for the collector |
| `statics` | address of the statics struct and its reference map |
| `init` | address of the initialization state global, or null |
| `name` | address of a text blob **only** when the program can observe the name (file 11 Section 4), else null |
| `vtable` | method addresses |

Records and tables are emitted in uid order; functions referenced only from these relocations carry `KEEP` (gap `JG-10`).

## 5. Inheritance, interfaces and dispatch

### 5.1 Virtual tables

Slots are inherited from the superclass and extended in method declaration order; overriding replaces the slot; a package-private method overridden only within its package gets the extra slots JVMS 5.4.5 requires. Abstract slots point to a stub that cannot be reached in a verified closed world (`unreachable`). `final` classes and methods keep slots only if needed by a supertype.

### 5.2 Devirtualization

Because the world is closed, class hierarchy analysis is sound: a call with one possible implementation among instantiated classes becomes a direct `call` after the null check.

### 5.3 Dynamic dispatch shape

```text
brif       null -> throw block
gep.field  %p_klass <- obj, header, field klass
load       %k <- %p_klass                      (klass is immutable after publication)
gep.field  %p_slot <- %k, record, vtable
gep.elem   %p_fn <- ptr, %p_slot, slot
load       %fn <- %p_slot
call       result, dst, %fn, obj, args         (call.ind form: value operand; invoke inside a protected range)
```

Head words: `0x20_030000_01040020`, `0x20_030000_01040007`, `0x20_030000_01040000`, `0x20_030000_01040007`, `0x20_030000_01040008`, `0x20_030000_01040000`, `0x20_030000_0001009B`.

Interface calls search the receiver's `itables` for the interface number (binary search, generated once per module) and call through the method table found; an absent entry throws `IncompatibleClassChangeError`. Default methods occupy table entries like other methods.

### 5.4 Type tests

| Target of `instanceof` or `checkcast` | Test |
| :--- | :--- |
| `final` class or array with a single possible record | pointer compare of `klass` |
| class | `(k.id - T.id) unsigned< T.span` |
| interface | bit `T.number` of `k.iface_bits` |
| array of reference `S[]` | `k` is an array class and its component passes the test for `S`, recursively; dimensions must match |
| array of primitive | exact record |
| `Object` | non-null |
| intersection cast | one `checkcast` per member, in class file order |

`null` is not an instance of anything and passes every `checkcast`.

## 6. Generics

| Rule | Statement |
| :--- | :--- |
| erasure | the class file is already erased; the lowering performs **no** instantiation, so no `INST` section and no `GENI` feature is produced |
| inserted casts | each `checkcast` of `javac` is kept; heap pollution therefore fails exactly where Java fails |
| bridge methods | ordinary methods |
| generic arrays, varargs warnings | no run-time effect beyond erasure |
| specialization | an optimization only (for example unboxed collections) and never observable; not part of the first build |
| recovery | `Signature` and `LocalVariableTypeTable` go to DCVBF (`RFRC` `generic_origin`) |

## 7. Boxing

`Integer.valueOf` and its siblings are library methods that preserve the required caches: `Boolean` two instances; `Byte` all values; `Short`, `Integer` and `Long` the range -128 to 127; `Character` 0 to 127. The `Integer` cache upper bound property is fixed at 127. `Float` and `Double` always allocate. Reference comparison of boxes therefore behaves as on a default JVM. Escape analysis may remove a box only when its identity cannot be observed.

## 8. Strings

| Item | Rule |
| :--- | :--- |
| representation | `String { header ; hash : i32 ; hash_zero : i8 ; length : i32 ; units : array(u16, 0) }`, immutable, UTF-16 code units, unpaired surrogates allowed |
| compact (Latin-1) storage | permitted as an unobservable library optimization; not in the first build |
| literals and constants | the text is a read-only `DATA` blob; the `String` object is created on first use into a writable global slot (`atomic.load acquire`, then `call` of the intern function), because read-only blobs cannot hold a collector-managed header |
| interning | all literals and `String.intern` share one table, so `==` on literals behaves as the JLS requires across the whole module |
| across fused blocks and modules | the table belongs to the Java runtime of the process, so literals of different blocks are identical |
| `hashCode` | the specified polynomial, cached |
| concatenation | `StringConcatFactory` call sites become a generated function per recipe that computes the length, allocates once and copies (file 11 Section 2); argument conversion calls follow left to right |
| `StringBuilder`, `StringBuffer` | library classes; `StringBuffer` methods are synchronized |
| conversion of floating values | the shortest-digits algorithm of the `Double.toString` and `Float.toString` specification |
| charsets | UTF-8, UTF-16 variants, ISO-8859-1 and US-ASCII built in; the default charset is UTF-8; others only as vendored tables |
| string deduplication, `substring` | `substring` copies |

## 9. Numerics

| Java rule | Lowering |
| :--- | :--- |
| integer overflow wraps | `add.wrap`, `sub.wrap`, `mul.wrap` |
| division truncates; `MIN / -1 = MIN`; zero throws | file 6 `idiv` |
| remainder sign follows the dividend | `srem` (proposed word `jw.srem_trunc`) |
| shift count masked to 5 or 6 bits | explicit `and` |
| floating point is IEEE 754 binary32 and binary64, round to nearest even, no extended precision, no contraction | operations with flags byte 0; word header `ORD` = 5 (strict) |
| comparisons with NaN are false except `!=` | ordered predicates and `une` |
| floating to integer saturates, NaN gives 0 | `fptosi.sat` |
| `floatToIntBits` / `doubleToLongBits` canonicalize NaN; the `Raw` forms do not | NaN test plus `select`, or `bitcast` |
| `Math.min` / `max` on floating values order `-0.0 < +0.0` and propagate NaN | library sequence with explicit tests |
| `Math.sqrt`, `Math.fma` | `fsqrt`, `fma` |
| `StrictMath.*` and `Math.*` transcendentals | fdlibm algorithms in the library; `Math` uses the same results (allowed by the error bounds), so output is target independent |
| `Math.addExact` and siblings | overflow test and `ArithmeticException` |
| `BigInteger`, `BigDecimal` | library classes; never mapped to native decimal types whose rules differ |
| default `float` formatting | specified algorithms only |
