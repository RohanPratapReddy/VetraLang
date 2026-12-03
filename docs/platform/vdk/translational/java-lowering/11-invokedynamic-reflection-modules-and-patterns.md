# INVOKEDYNAMIC, HANDLES, REFLECTION, ANNOTATIONS, MODULES, RECORDS, SEALED TYPES, PATTERNS AND SWITCH

- **NOTE**: Status **DESIGN**. Decisions JD-11 and JD-12.

## 1. Principle

An `invokedynamic` or dynamic constant is linked **at translation time**: the engine does not run the bootstrap method. It recognizes the bootstrap by its exact owner, name and descriptor, validates the static arguments, and generates code with the documented semantics of that bootstrap. Any other bootstrap is `ERR_TRANSLATE_LOWERING_UNSUPPORTED` naming it. A user-defined bootstrap is therefore refused. The generated code ends in ordinary `call` words (`0x20_030000_0001009B`).

## 2. The closed bootstrap list

| Bootstrap | Emitted by | Lowering |
| :--- | :--- | :--- |
| `LambdaMetafactory.metafactory` | lambdas, method references | Section 3.1 |
| `LambdaMetafactory.altMetafactory` | intersection casts, markers, bridges | as above with the extra interfaces and bridges; the serializable flag is refused (`ERR_TRANSLATE_LOWERING_FORBIDDEN`) |
| `StringConcatFactory.makeConcat`, `makeConcatWithConstants` | string `+` | a generated function per (recipe, descriptor, constants): convert arguments in order (`String.valueOf` semantics, `null` gives `"null"`), compute length, allocate once, copy |
| `ObjectMethods.bootstrap` | record `equals`, `hashCode`, `toString` | Section 7 |
| `SwitchBootstraps.typeSwitch` | pattern `switch` | Section 8 |
| `SwitchBootstraps.enumSwitch` | `switch` mixing enum constants and patterns | Section 8 |
| `ConstantBootstraps.nullConstant`, `primitiveClass`, `enumConstant`, `getStaticFinal`, `invoke` (only of a listed side-effect-free factory such as `Enum.EnumDesc.of` and `ClassDesc.of`), `explicitCast` | dynamic constants | evaluated to a constant at translation, or to a lazily filled global when an object is needed |

Bootstrap arguments that do not match the expected kinds are `ERR_TRANSLATE_JAVA_BOOTSTRAP_ARGUMENT_INVALID`. Cyclic dynamic constants are refused. Linkage errors that a JVM would raise lazily are raised at translation.

## 3. Method handles, method types, variable handles

| Construct | Lowering |
| :--- | :--- |
| `CONSTANT_MethodHandle` kinds 1 to 4 (field get and put) | a static descriptor; invocation inlines the field access with its guard |
| kinds 5, 6, 7, 9 (virtual, static, special, interface) | direct or dispatched call |
| kind 8 (`newInvokeSpecial`) | allocation plus constructor call |
| `CONSTANT_MethodType` | an immutable constant object |
| `invoke`, `invokeExact` on a handle that is **constant** (an `ldc`, or a `static final` field assigned from a lookup chain the engine can evaluate) | direct call with the specified adaptations; `WrongMethodTypeException` cases become translation errors |
| `MethodHandles.lookup().findX(...)` with constant class, name and type in a static initializer | evaluated at translation (this replaces the blanket refusal of engine 26.4.1 only for fully constant chains; default **off** until the owner confirms, OQ-J06) |
| handle combinators, `asType`, `bindTo`, non-constant handles | `ERR_TRANSLATE_JAVA_METHOD_HANDLE_NOT_CONSTANT` |
| `VarHandle` constant | access modes of file 10 Section 4 with coordinate checks |

With the default (lookups refused), only `ldc` handles and bootstrap arguments exist; `VarHandle` use then needs OQ-J06 and the refusal is the diagnostic above.

### 3.1 Lambdas and method references

For each call site the engine synthesizes a final class: header, one field per captured argument; an interface table with the functional method (and bridges) calling the implementation method handle with captures first, then the interface arguments, applying boxing, unboxing, widening and `checkcast` as the metafactory specifies.

| Rule | Statement |
| :--- | :--- |
| non-capturing | one lazily created instance per call site |
| capturing | a new instance per evaluation; fields stored then `fence` release |
| bound method reference with a null receiver | throws at evaluation (the `javac` null check) |
| class identity and names | unspecified in Java; the synthesized class has a stable internal id |
| initialization trigger | evaluating the site does not initialize the implementation class; the first invocation does, if it is a static or constructor handle |
| recovery | `RFRC` item `lambda_form` (engine 23.4) |

A worked listing with words is in [`17-worked-examples.md`](17-worked-examples.md) Section 3.

## 4. Reflection and class facts

Refused (`ERR_TRANSLATE_LOWERING_FORBIDDEN`): `java.lang.reflect` member lookup and invocation, `Class.forName`, `getMethod` and relatives, `newInstance`, `Proxy`, `setAccessible`, annotation reading, `ClassLoader`, `ServiceLoader`, serialization, JNDI.

Allowed, as **closed static facts**:

| Member | Lowering |
| :--- | :--- |
| `C.class` | the address of the mirror object of a class record |
| `Object.getClass` | load `klass`, then the mirror |
| mirror `==`, `isInstance`, `cast`, `isAssignableFrom` | record tests |
| `getName`, `getSimpleName`, `toString` of a mirror | a text blob, emitted only for classes whose mirror can reach such a call; the analysis is conservative (every class reaching `Object.toString` printing keeps its name) |
| `isInterface`, `isArray`, `isEnum`, `isRecord`, `getComponentType`, `getSuperclass` | record fields |
| `getEnumConstants`, `Enum.valueOf(Class, String)`, `EnumSet`, `EnumMap` | per-enum tables |
| `Array.newInstance` with a constant component class | array creation |
| `desiredAssertionStatus` | build constant |

Names in `DATA` are program text that Java makes observable; they are the only names in the plain module and are listed in the translation report.

## 5. Annotations

No run-time effect. Retained in DCVBF (`RFRC` `attribute_list` and the engine's annotation item). Annotation processing at build time is not run (JD-14). Annotations that other tools interpret (injection, persistence, serialization frameworks) therefore do nothing, and frameworks that depend on reflection cannot be lowered.

## 6. Modules

| Item | Rule |
| :--- | :--- |
| module graph | resolved at translation from `module-info`: `requires` (with `transitive`, `static`), `exports`, `opens`, qualified forms, `uses`, `provides` |
| enforcement | readability and exports are checked for every resolved reference; split packages refused (`ERR_TRANSLATE_JAVA_MODULE_RESOLUTION`) |
| `opens` | no effect (reflection refused) |
| `uses`, `provides` | `ServiceLoader` refused; recorded in recovery |
| class path code | the unnamed module |
| module import declarations | resolved by `javac` |
| `ModuleMainClass` | selects the entry class in whole-program mode |
| `Module`, `ModuleLayer` API | refused |

## 7. Records

A record is a final class with final fields and accessors. `ObjectMethods.bootstrap` sites lower to generated functions over the component getter handles:

| Method | Semantics |
| :--- | :--- |
| `equals` | same record class and each component equal: references by `Objects.equals`, primitives as by the wrapper `compare` (so `NaN` equals `NaN`, `0.0` differs from `-0.0`) |
| `hashCode` | unspecified by the platform; the engine uses `31 * h + hash(component)` over the components in order, starting from 0, and records this choice as part of the determinism contract |
| `toString` | `Name[a=1, b=x]` with the simple name |

## 8. Pattern matching and `switch`

`typeSwitch(target, restart)` and `enumSwitch` become a generated function that returns:

| Result | Condition |
| :-: | :--- |
| -1 | target is null |
| `i >= restart` | first label at or after `restart` that matches: class (`instanceof`), `String` or `Integer` constant (`equals`), enum constant (identity), a primitive class label whose type equals the static type of the selector (`javac` emits this for primitive record components; the match always succeeds). Labels that require a conversion are preview and refused |
| number of labels | no label matches |

The surrounding bytecode (the `tableswitch`, guard evaluation, restart with the next index, `MatchException`) lowers by file 6 with `$switch` (`0x20_030000_00010026`). Record deconstruction calls the accessors; the catch-all entry that wraps accessor failures in `MatchException` is an ordinary handler.

## 9. Sealed types

`PermittedSubclasses` is validated (file 4 Section 3.1). It narrows class hierarchy analysis. Exhaustiveness is a compile-time property; the run-time default edge of `javac` is kept, never replaced by `unreachable`, because separately built class files could violate it (they are then rejected at translation, and the edge is defence in depth).

## 10. Enums

`ordinal`, `name`, `values`, `valueOf` as ordinary library behaviour; `EnumDesc` constants through Section 2.
