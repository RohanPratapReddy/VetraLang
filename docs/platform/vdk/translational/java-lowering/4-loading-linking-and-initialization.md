# LOADING, LINKING AND INITIALIZATION

- **NOTE**: Status **DESIGN**. JVMS chapter 5 and JLS chapter 12, applied to a closed world at translation time (JD-06, JD-10).

## 1. The class set

| Rule | Statement |
| :--- | :--- |
| membership | the classes of the unit, the vendored archives named by the pin file and the platform surface |
| uniqueness | one binary name, one definition; a duplicate is `ERR_TRANSLATE_JAVA_LINKAGE_CONFLICT` (there is exactly one defining loader) |
| reachability | starting from the roots (exports of the blocks, the entry point, `<clinit>` of reached classes, methods that override a reached virtual slot, constant method handles), a worklist adds referenced classes and members; unreached members are not lowered |
| roots from reflection | none: because reflection by name is refused, reachability is exact |
| missing class | `ERR_TRANSLATE_JAVA_CLASS_UNRESOLVED` naming the referencing member; a missing class referenced only by unreached code is not an error |
| platform packages | a user or vendored class in `java.*` or `javax.*` packages of the platform surface is refused |

## 2. Creation and loading

Loading, defining and class loader delegation have no run-time form. `Class.forName`, `ClassLoader` methods, `defineClass`, `defineHiddenClass`, `ServiceLoader`, `URLClassLoader`, agents and instrumentation are refused (`ERR_TRANSLATE_LOWERING_FORBIDDEN`, PGX-2, PGX-3). Loading constraints between loaders cannot arise.

## 3. Linking

### 3.1 Hierarchy

Superclass and superinterface relations are checked for cycles, final superclass or overridden `final` method, interface used as class, and sealed constraints: a direct subclass of a sealed class or interface must be listed in `PermittedSubclasses`, be in the same module (or package for the unnamed module), and directly extend it (`ERR_TRANSLATE_JAVA_SEALED_OR_NEST_VIOLATION`).

### 3.2 Resolution (JVMS 5.4.3)

Every symbolic reference reachable from lowered code is resolved at translation time with the JVMS algorithms for classes, fields, methods, interface methods, method types and handles, and dynamic constants and call sites. A resolution that would raise `NoSuchFieldError`, `NoSuchMethodError`, `IllegalAccessError`, `IncompatibleClassChangeError`, `AbstractMethodError` or `InstantiationError` at run time is a **translation error** (`ERR_TRANSLATE_JAVA_LINKAGE_CONFLICT` with the JVM error name in the message). This is stricter than a JVM, which fails only when the instruction runs (OQ-J05).

### 3.3 Access control (JVMS 5.4.4)

`public`, `protected` (including the receiver type rule), package and `private` access, nest mates (`NestHost` and `NestMembers` must agree in both directions) and module readability and exports are enforced at translation time. After lowering, access control has no run-time representation.

### 3.4 Method selection and override (JVMS 5.4.5, 5.4.6)

For each concrete class the selected implementation of each virtual and interface slot is computed with the JVMS selection rules, including package-private override chains, default methods and the maximally-specific interface method rule. Two unrelated maximally-specific defaults that are actually invoked give the error of 3.2.

### 3.5 Preparation (JVMS 5.4.2)

Static fields of a class become fields of one **statics struct** in a `GLOBAL` entity per class (zero initialized, or initialized from `ConstantValue` through the global's constant). The reference compiler's single data image (gap `JG-12`) is not a constraint of the format.

## 4. Initialization (JLS 12.4, JVMS 5.5)

### 4.1 Triggers

`new`, `getstatic`, `putstatic` and `invokestatic` (except reads of constant variables, which `javac` inlines), the first invocation of a constant method handle of those kinds, subclass initialization (superclass first, then superinterfaces that declare a default method, in the left-to-right preorder of JVMS 5.5), and initialization of the entry class.

### 4.2 Build-time initialization

A `<clinit>` is evaluated at translation time and becomes initial `DATA` only when the evaluator proves: it only stores constants of primitive type or `null` into its own class's statics, allocates nothing, calls nothing and cannot throw. Such a class needs no guard. No other build-time evaluation of user code happens.

### 4.3 Guards

Every other class has a state global `i32` (`0` uninitialized, `1` in progress, `2` initialized, `3` erroneous), an owner routine word and a monitor. At each trigger point not dominated by an earlier guard for the same class (and not inside the class's own initialization, where JLS recursion rules apply):

```text
(%t_state, %p_state, acquire) -> %s : atomic.load
(%s, #2, bb_ready(), bb_slow()) -> ctl : brcmp.eq.i
bb_slow:  (@clinit_enter_C, []) -> - : call        # invoke inside a protected range
          () -> ctl : br bb_ready
```

Head words of this shape, in order: `atomic.load` acquire `0x20_030200_01040002`, `brcmp` `0x20_030000_01040021` (predicate `$eq`), `call` `0x20_030000_0001009B` with the guard function as a `0x84` operand, `br` `0x20_030000_00010049`.

`clinit_enter_C` is generated Vetra-level code implementing the twelve steps of JVMS 5.5: lock the class's monitor; wait while another routine initializes; return if this routine is already initializing (recursion) or the class is initialized; throw `NoClassDefFoundError` if erroneous; mark in progress; initialize the superclass and the default-method superinterfaces; run `<clinit>`; on normal completion publish state `2` with `atomic.store release` and notify; on failure wrap a non-`Error` throwable in `ExceptionInInitializerError`, publish state `3`, notify and throw.

| Property | Statement |
| :--- | :--- |
| order | identical to the JLS: lazy, textual order inside `<clinit>`, superclass first |
| deadlock | a cycle of two routines initializing mutually dependent classes deadlocks exactly as on a JVM; the runtime wait-for report names the classes |
| suspension | waiting parks the routine (ASYNC), never the worker |
| determinism | with one worker, the order of initialization is fixed |
| fused blocks | the init phase calls the guards of the exported classes in declaration order before the first body block (engine Section 21.6 rule 2) |
| VVM | no VVM or VBF feature is needed (gap `JG-09`); if R6-VVM-12 is fixed, the module initializer may run only build-time facts, never user `<clinit>` |

## 5. Instance initialization

`<init>` methods are ordinary functions with the receiver as first parameter. `javac` places the superclass constructor call, field initializers and instance initializer blocks; flexible constructor bodies store fields before the `super(...)` call; the lowering keeps the bytecode order. A constructor that writes `final` fields ends with `fence release` before every normal return (file 10 Section 5).

## 6. Entry points and exit

| Mode | Entry |
| :--- | :--- |
| fused block | the generated static methods; one export per block symbol |
| whole program | the launch protocol of JLS 12.1.4: in the entry class, a `static void main(String[])` or `main()`, otherwise an instance `main` with or without the array, on an instance made with the no-argument constructor; the choice is made at translation time; none or ambiguous is `ERR_TRANSLATE_JAVA_ENTRY_POINT_INVALID` |
| arguments | converted from the entry's argument vector with strict UTF-8 decoding |
| termination | the program ends when the entry returns and all non-daemon routines have ended; shutdown hooks then run; an uncaught throwable of the main routine prints its report to standard error and gives status 1 |

## 7. Unloading, redefinition

None. `Instrumentation`, hot swap and class unloading do not exist.
