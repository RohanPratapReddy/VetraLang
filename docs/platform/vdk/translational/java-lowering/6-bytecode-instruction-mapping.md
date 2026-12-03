# JVM INSTRUCTION SET MAPPING

- **NOTE**: Status **DESIGN**. JVMS chapter 6, Java SE 27: 202 instructions (opcodes `00` to `c9`) and three reserved opcodes (`ca`, `fe`, `ff`). VBF mnemonics are those of [`../../../vbf/6-operation-set.md`](../../../vbf/6-operation-set.md); no new VBF operation is used. The 64-bit words are those of [`19-unified-64-bit-words.md`](19-unified-64-bit-words.md).

## 1. Notation

| Macro | Expansion |
| :--- | :--- |
| `NP(x)` | `(x, null) -> %c : icmp.eq`, `brif` to a throw path that raises `NullPointerException` (file 8 Section 4). Omitted when `x` is proven non-null (`this`, a fresh allocation, an earlier check on a dominating path) |
| `IDX(a,i)` | `NP(a)`; load the length; `brcmp.uge i, len` to a throw path that raises `ArrayIndexOutOfBoundsException`. Omitted only when range analysis proves `0 <= i < len` |
| `INIT(C)` | the class guard of file 4 Section 4.3 |
| `C(...)` | `call`, or `invoke` with an unwind edge when the instruction lies in a protected range (any call may throw) |
| `rt:x` | a runtime-support import `frt_java_x` (existing names of engine 26.4.4) or a proposed one marked `+` (file 14 Section 8) |
| `slot` | an abstract stack or local slot; no VBF instruction |
| `AL(T)` | heap read of a field or element: `atomic.load` or `load.n` by the rule of file 10 Section 4 |
| `AS(T)` | heap write: `atomic.store` or `store.n`, plus the card barrier for references (file 9 Section 5) |

## 1a. Words

Every row below ends with the **head words** of its operations, in emission order, in the unified 64-bit format of [`19-unified-64-bit-words.md`](19-unified-64-bit-words.md). Each head word is followed by its operand words (Section 6 there). `none` means that the instruction only renames values. Words with sub-domain `0104` are **proposed** (JP-W1).

| Macro | Head words |
| :--- | :--- |
| `NP` | `0x20_030000_00010013` `0x20_030000_01040020` |
| `IDX` | `NP` `0x20_030000_01040007` `0x20_030000_01040000` `0x20_030000_01040021` |
| `INIT` | `0x20_030200_01040002` `0x20_030000_01040021` `C` (slow path) |
| `C` | call `0x20_030000_0001009B`, or invoke `0x20_030000_01040022`; the callee is a `0x84` entity, a `0x83` import or a value |
| `AL` | shared: `0x20_030000_01040002` (`ORD` by file 10); confined: `0x20_030000_01040000` |
| `AS` | shared: `0x20_030000_01040003`; confined: `0x20_030000_01040001` |

## 2. Constants

| Op | Mnemonic | Lowering | Head words |
| :-: | :--- | :--- | :--- |
| `00` | `nop` | nothing | none |
| `01` | `aconst_null` | `zero` of the reference pointer type | `0x20_030000_00000128` |
| `02` | `iconst_m1` | `iconst.32 #-1` (all constants fold into immediate forms where VBF 6 Section 3 requires) | `0x20_030000_0000006C` |
| `03` | `iconst_0` | `iconst.32 #0` | `0x20_030000_0000006C` |
| `04` | `iconst_1` | `iconst.32 #1` | `0x20_030000_0000006C` |
| `05` | `iconst_2` | `iconst.32 #2` | `0x20_030000_0000006C` |
| `06` | `iconst_3` | `iconst.32 #3` | `0x20_030000_0000006C` |
| `07` | `iconst_4` | `iconst.32 #4` | `0x20_030000_0000006C` |
| `08` | `iconst_5` | `iconst.32 #5` | `0x20_030000_0000006C` |
| `09` | `lconst_0` | `iconst.64 #0` | `0x20_030000_0000006C` |
| `0a` | `lconst_1` | `iconst.64 #1` | `0x20_030000_0000006C` |
| `0b` | `fconst_0` | `fconst f32` bits `00000000` | `0x20_030000_0000006C` |
| `0c` | `fconst_1` | `fconst f32` 1.0 | `0x20_030000_0000006C` |
| `0d` | `fconst_2` | `fconst f32` 2.0 | `0x20_030000_0000006C` |
| `0e` | `dconst_0` | `fconst f64` 0.0 | `0x20_030000_0000006C` |
| `0f` | `dconst_1` | `fconst f64` 1.0 | `0x20_030000_0000006C` |
| `10` | `bipush` | `iconst.32` of the sign-extended byte | `0x20_030000_0000006C` |
| `11` | `sipush` | `iconst.32` of the sign-extended short | `0x20_030000_0000006C` |
| `12` | `ldc` | `Integer`, `Float`: constant; `String`: literal slot (file 7 Section 8); `Class`: mirror address; `MethodType`, `MethodHandle`: static constant object; `Dynamic`: bootstrap list (file 11 Section 2) | `0x20_030000_0000006C` (or `addr` `0x20_030000_00010087`) |
| `13` | `ldc_w` | as `ldc` | `0x20_030000_0000006C` |
| `14` | `ldc2_w` | `iconst.64`, `fconst f64`, or a category 2 `Dynamic` | `0x20_030000_0000006C` |

## 3. Loads, stores and array access

| Op | Mnemonic | Lowering | Head words |
| :-: | :--- | :--- | :--- |
| `15` | `iload` | `slot` | none |
| `16` | `lload` | `slot` | none |
| `17` | `fload` | `slot` | none |
| `18` | `dload` | `slot` | none |
| `19` | `aload` | `slot` | none |
| `1a` | `iload_0` | `slot` | none |
| `1b` | `iload_1` | `slot` | none |
| `1c` | `iload_2` | `slot` | none |
| `1d` | `iload_3` | `slot` | none |
| `1e` | `lload_0` | `slot` | none |
| `1f` | `lload_1` | `slot` | none |
| `20` | `lload_2` | `slot` | none |
| `21` | `lload_3` | `slot` | none |
| `22` | `fload_0` | `slot` | none |
| `23` | `fload_1` | `slot` | none |
| `24` | `fload_2` | `slot` | none |
| `25` | `fload_3` | `slot` | none |
| `26` | `dload_0` | `slot` | none |
| `27` | `dload_1` | `slot` | none |
| `28` | `dload_2` | `slot` | none |
| `29` | `dload_3` | `slot` | none |
| `2a` | `aload_0` | `slot` | none |
| `2b` | `aload_1` | `slot` | none |
| `2c` | `aload_2` | `slot` | none |
| `2d` | `aload_3` | `slot` | none |
| `2e` | `iaload` | `IDX`; `gep.elem.pu`; `AL(i32)` | `IDX` `0x20_030000_01040008` `AL` |
| `2f` | `laload` | `IDX`; `AL(i64)` | `IDX` `0x20_030000_01040008` `AL` |
| `30` | `faload` | `IDX`; `AL(i32)`; `bitcast f32` | `IDX` `0x20_030000_01040008` `AL` `0x20_030000_00000122` |
| `31` | `daload` | `IDX`; `AL(i64)`; `bitcast f64` | `IDX` `0x20_030000_01040008` `AL` `0x20_030000_00000122` |
| `32` | `aaload` | `IDX`; `AL(ref)` | `IDX` `0x20_030000_01040008` `AL` |
| `33` | `baload` | `IDX`; `AL(i8)`; `sext i32` (for `boolean[]` the stored value is 0 or 1) | `IDX` `0x20_030000_01040008` `AL` `0x20_030000_0000011C` |
| `34` | `caload` | `IDX`; `AL(i16)`; `zext i32` | `IDX` `0x20_030000_01040008` `AL` `0x20_030000_0000011C` |
| `35` | `saload` | `IDX`; `AL(i16)`; `sext i32` | `IDX` `0x20_030000_01040008` `AL` `0x20_030000_0000011C` |
| `36` | `istore` | `slot` | none |
| `37` | `lstore` | `slot` | none |
| `38` | `fstore` | `slot` | none |
| `39` | `dstore` | `slot` | none |
| `3a` | `astore` | `slot` | none |
| `3b` | `istore_0` | `slot` | none |
| `3c` | `istore_1` | `slot` | none |
| `3d` | `istore_2` | `slot` | none |
| `3e` | `istore_3` | `slot` | none |
| `3f` | `lstore_0` | `slot` | none |
| `40` | `lstore_1` | `slot` | none |
| `41` | `lstore_2` | `slot` | none |
| `42` | `lstore_3` | `slot` | none |
| `43` | `fstore_0` | `slot` | none |
| `44` | `fstore_1` | `slot` | none |
| `45` | `fstore_2` | `slot` | none |
| `46` | `fstore_3` | `slot` | none |
| `47` | `dstore_0` | `slot` | none |
| `48` | `dstore_1` | `slot` | none |
| `49` | `dstore_2` | `slot` | none |
| `4a` | `dstore_3` | `slot` | none |
| `4b` | `astore_0` | `slot` | none |
| `4c` | `astore_1` | `slot` | none |
| `4d` | `astore_2` | `slot` | none |
| `4e` | `astore_3` | `slot` | none |
| `4f` | `iastore` | `IDX`; `AS(i32)` | `IDX` `0x20_030000_01040008` `AS` |
| `50` | `lastore` | `IDX`; `AS(i64)` | `IDX` `0x20_030000_01040008` `AS` |
| `51` | `fastore` | `IDX`; `bitcast i32`; `AS(i32)` | `IDX` `0x20_030000_00000122` `0x20_030000_01040008` `AS` |
| `52` | `dastore` | `IDX`; `bitcast i64`; `AS(i64)` | `IDX` `0x20_030000_00000122` `0x20_030000_01040008` `AS` |
| `53` | `aastore` | `IDX`; array store check (value `null`, or assignable to the array's component class, else `ArrayStoreException`); `AS(ref)` | `IDX` `C` `0x20_030000_01040008` `AS` |
| `54` | `bastore` | `IDX`; `trunc i8` (`and.i #1` first for `boolean[]`); `AS(i8)` | `IDX` `0x20_030000_01040014` `0x20_030000_01040008` `AS` |
| `55` | `castore` | `IDX`; `trunc i16`; `AS(i16)` | `IDX` `0x20_030000_01040014` `0x20_030000_01040008` `AS` |
| `56` | `sastore` | `IDX`; `trunc i16`; `AS(i16)` | `IDX` `0x20_030000_01040014` `0x20_030000_01040008` `AS` |

## 4. Stack manipulation

| Op | Mnemonic | Lowering | Head words |
| :-: | :--- | :--- | :--- |
| `57` | `pop` | `slot` | none |
| `58` | `pop2` | `slot` | none |
| `59` | `dup` | `slot` | none |
| `5a` | `dup_x1` | `slot` | none |
| `5b` | `dup_x2` | `slot` | none |
| `5c` | `dup2` | `slot` | none |
| `5d` | `dup2_x1` | `slot` | none |
| `5e` | `dup2_x2` | `slot` | none |
| `5f` | `swap` | `slot` | none |

## 5. Arithmetic and logic

| Op | Mnemonic | Lowering | Head words |
| :-: | :--- | :--- | :--- |
| `60` | `iadd` | `add.wrap` | `0x20_030000_00000074` |
| `61` | `ladd` | `add.wrap` | `0x20_030000_00000074` |
| `62` | `fadd` | `fadd` with flags byte 0 (strict, no contraction) | `0x20_030A00_00000000` |
| `63` | `dadd` | `fadd` | `0x20_030A00_00000000` |
| `64` | `isub` | `sub.wrap` | `0x20_030000_00000075` |
| `65` | `lsub` | `sub.wrap` | `0x20_030000_00000075` |
| `66` | `fsub` | `fsub` | `0x20_030A00_00000001` |
| `67` | `dsub` | `fsub` | `0x20_030A00_00000001` |
| `68` | `imul` | `mul.wrap` | `0x20_030000_00000076` |
| `69` | `lmul` | `mul.wrap` | `0x20_030000_00000076` |
| `6a` | `fmul` | `fmul` | `0x20_030A00_00000002` |
| `6b` | `dmul` | `fmul` | `0x20_030A00_00000002` |
| `6c` | `idiv` | divisor zero: branch to `ArithmeticException`; then `%m = icmp.eq b, -1`; `%d = select %m, 1, b`; `%q = sdiv a, %d`; `select %m, neg.wrap a, %q` (so `MIN / -1` gives `MIN` and `sdiv` never traps) | `0x20_030000_0000006C` `0x20_030000_01040021` `0x20_030000_00010013` `0x20_030000_00010040` `0x20_030000_01040010` `0x20_030000_00000075` `0x20_030000_00010040` |
| `6d` | `ldiv` | as `idiv` on `i64` | `0x20_030000_0000006C` `0x20_030000_01040021` `0x20_030000_00010013` `0x20_030000_00010040` `0x20_030000_01040010` `0x20_030000_00000075` `0x20_030000_00010040` |
| `6e` | `fdiv` | `fdiv` | `0x20_030A00_00000003` |
| `6f` | `ddiv` | `fdiv` | `0x20_030A00_00000003` |
| `70` | `irem` | zero check and divisor substitution as `idiv`; `srem a, %d` (result 0 for divisor `-1`) | `0x20_030000_0000006C` `0x20_030000_01040021` `0x20_030000_00010013` `0x20_030000_00010040` `0x20_030000_01040011` |
| `71` | `lrem` | as `irem` on `i64` | `0x20_030000_0000006C` `0x20_030000_01040021` `0x20_030000_00010013` `0x20_030000_00010040` `0x20_030000_01040011` |
| `72` | `frem` | `frem` (VBF: sign of the dividend, the `fmod` convention, equal to the JVMS definition) | `0x20_030A00_01040013` |
| `73` | `drem` | `frem` | `0x20_030A00_01040013` |
| `74` | `ineg` | `neg.wrap` | `0x20_030000_00000075` |
| `75` | `lneg` | `neg.wrap` | `0x20_030000_00000075` |
| `76` | `fneg` | `fneg` | `0x20_030A00_0000000F` |
| `77` | `dneg` | `fneg` | `0x20_030A00_0000000F` |
| `78` | `ishl` | `and.i count, #31`; `shl.def` | `0x20_030000_00010002` `0x20_030000_00010004` |
| `79` | `lshl` | `and.i count, #63`; `zext i64`; `shl.def` | `0x20_030000_00010002` `0x20_030000_0000011C` `0x20_030000_00010004` |
| `7a` | `ishr` | `and.i #31`; `ashr.def` | `0x20_030000_00010002` `0x20_030000_01040012` |
| `7b` | `lshr` | `and.i #63`; `zext i64`; `ashr.def` (the JVM `lshr` is the arithmetic long shift) | `0x20_030000_00010002` `0x20_030000_0000011C` `0x20_030000_01040012` |
| `7c` | `iushr` | `and.i #31`; `lshr.def` | `0x20_030000_00010002` `0x20_030000_00010005` |
| `7d` | `lushr` | `and.i #63`; `zext i64`; `lshr.def` | `0x20_030000_00010002` `0x20_030000_0000011C` `0x20_030000_00010005` |
| `7e` | `iand` | `and` | `0x20_030000_00010002` |
| `7f` | `land` | `and` | `0x20_030000_00010002` |
| `80` | `ior` | `or` | `0x20_030000_00010003` |
| `81` | `lor` | `or` | `0x20_030000_00010003` |
| `82` | `ixor` | `xor` (`xor.i #-1` for `~`) | `0x20_030000_00010001` |
| `83` | `lxor` | `xor` | `0x20_030000_00010001` |
| `84` | `iinc` | `add.i` on the local's value | `0x20_030000_00000074` |

## 6. Conversions and comparisons

| Op | Mnemonic | Lowering | Head words |
| :-: | :--- | :--- | :--- |
| `85` | `i2l` | `sext i64` | `0x20_030000_0000011C` |
| `86` | `i2f` | `sitofp f32` | `0x20_030A00_0000011E` |
| `87` | `i2d` | `sitofp f64` | `0x20_030A00_0000011E` |
| `88` | `l2i` | `trunc i32` | `0x20_030000_01040014` |
| `89` | `l2f` | `sitofp f32` | `0x20_030A00_0000011E` |
| `8a` | `l2d` | `sitofp f64` | `0x20_030A00_0000011E` |
| `8b` | `f2i` | `fptosi.sat i32` (NaN gives 0) | `0x20_030A00_01040015` |
| `8c` | `f2l` | `fptosi.sat i64` | `0x20_030A00_01040015` |
| `8d` | `f2d` | `fcvt f64` | `0x20_030A00_0000011E` |
| `8e` | `d2i` | `fptosi.sat i32` | `0x20_030A00_01040015` |
| `8f` | `d2l` | `fptosi.sat i64` | `0x20_030A00_01040015` |
| `90` | `d2f` | `fcvt f32` | `0x20_030A00_0000011E` |
| `91` | `i2b` | `trunc i8`; `sext i32` | `0x20_030000_01040014` `0x20_030000_0000011C` |
| `92` | `i2c` | `trunc i16`; `zext i32` | `0x20_030000_01040014` `0x20_030000_0000011C` |
| `93` | `i2s` | `trunc i16`; `sext i32` | `0x20_030000_01040014` `0x20_030000_0000011C` |
| `94` | `lcmp` | `select(icmp.slt, -1, select(icmp.eq, 0, 1))`; when the result only feeds an `if<cond>`, the two fold into one `brcmp` | `0x20_030000_00010013` `0x20_030000_00010040` `0x20_030000_00010011` `0x20_030000_00010040` |
| `95` | `fcmpl` | `select(fcmp ogt, 1, select(fcmp oeq, 0, -1))` (NaN gives -1) | `0x20_030A00_00010013` `0x20_030000_00010040` `0x20_030A00_00010012` `0x20_030000_00010040` |
| `96` | `fcmpg` | `select(fcmp olt, -1, select(fcmp oeq, 0, 1))` (NaN gives 1) | `0x20_030A00_00010013` `0x20_030000_00010040` `0x20_030A00_00010011` `0x20_030000_00010040` |
| `97` | `dcmpl` | as `fcmpl` | `0x20_030A00_00010013` `0x20_030000_00010040` `0x20_030A00_00010012` `0x20_030000_00010040` |
| `98` | `dcmpg` | as `fcmpg` | `0x20_030A00_00010013` `0x20_030000_00010040` `0x20_030A00_00010011` `0x20_030000_00010040` |

## 7. Control transfer

| Op | Mnemonic | Lowering | Head words |
| :-: | :--- | :--- | :--- |
| `99` | `ifeq` | `brcmp.eq.i v, #0` | `0x20_030000_01040021` |
| `9a` | `ifne` | `brcmp.ne.i` | `0x20_030000_01040021` |
| `9b` | `iflt` | `brcmp.slt.i` | `0x20_030000_01040021` |
| `9c` | `ifge` | `brcmp.sge.i` | `0x20_030000_01040021` |
| `9d` | `ifgt` | `brcmp.sgt.i` | `0x20_030000_01040021` |
| `9e` | `ifle` | `brcmp.sle.i` | `0x20_030000_01040021` |
| `9f` | `if_icmpeq` | `brcmp.eq` | `0x20_030000_01040021` |
| `a0` | `if_icmpne` | `brcmp.ne` | `0x20_030000_01040021` |
| `a1` | `if_icmplt` | `brcmp.slt` | `0x20_030000_01040021` |
| `a2` | `if_icmpge` | `brcmp.sge` | `0x20_030000_01040021` |
| `a3` | `if_icmpgt` | `brcmp.sgt` | `0x20_030000_01040021` |
| `a4` | `if_icmple` | `brcmp.sle` | `0x20_030000_01040021` |
| `a5` | `if_acmpeq` | `icmp.eq` on pointers; `brif` (VBF has no fused pointer compare) | `0x20_030000_00010013` `0x20_030000_01040020` |
| `a6` | `if_acmpne` | `icmp.ne`; `brif` | `0x20_030000_00010013` `0x20_030000_01040020` |
| `a7` | `goto` | `br`; a backward target gets the safepoint poll (file 9 Section 6) | `0x20_030000_00010049` (backward: `0x20_120000_01040032` first) |
| `a8` | `jsr` | refused, `ERR_TRANSLATE_JAVA_LEGACY_INSTRUCTION` | refused |
| `a9` | `ret` | refused, same | refused |
| `aa` | `tableswitch` | `switch` with ascending case values; entries equal to the default are dropped | `0x20_030000_00010026` |
| `ab` | `lookupswitch` | `switch` | `0x20_030000_00010026` |
| `ac` | `ireturn` | narrow to the declared `boolean`, `byte`, `char`, `short` result (JVMS), monitor exit of a synchronized method, root frame pop, `ret` | `0x20_030000_0001004D` |
| `ad` | `lreturn` | as above, `ret` | `0x20_030000_0001004D` |
| `ae` | `freturn` | `ret` | `0x20_030000_0001004D` |
| `af` | `dreturn` | `ret` | `0x20_030000_0001004D` |
| `b0` | `areturn` | `ret` | `0x20_030000_0001004D` |
| `b1` | `return` | `ret.void`; a constructor with final fields emits `fence release` first | `0x20_020000_0001004D` |

## 8. References

| Op | Mnemonic | Lowering | Head words |
| :-: | :--- | :--- | :--- |
| `b2` | `getstatic` | `INIT(C)`; `gaddr` statics; `gep.field.p`; `AL` | `INIT` `0x20_030000_00010087` `0x20_030000_01040007` `AL` |
| `b3` | `putstatic` | `INIT(C)`; `gaddr`; `AS` | `INIT` `0x20_030000_00010087` `0x20_030000_01040007` `AS` |
| `b4` | `getfield` | `NP`; `ptrcast`; `gep.field.p`; `AL` | `NP` `0x20_030000_01040009` `0x20_030000_01040007` `AL` |
| `b5` | `putfield` | `NP`; `gep.field.p`; `AS` | `NP` `0x20_030000_01040009` `0x20_030000_01040007` `AS` |
| `b6` | `invokevirtual` | `NP(receiver)`; if the target is `private`, `final`, or has one implementation in the closed set: `C` direct; else load class record, load vtable slot (file 7 Section 5), `call.ind` or `invoke.ind`; signature-polymorphic targets (`MethodHandle.invoke*`, `VarHandle` accessors): file 11 Section 3 | `NP` [`0x20_030000_01040007` `AL` ...] `C` |
| `b7` | `invokespecial` | `NP`; direct `C` (constructors, private methods, `super.m()`, interface super calls) | `NP` `C` |
| `b8` | `invokestatic` | `INIT(C)`; direct `C`; platform members go to the mapping table (file 13) | `INIT` `C` |
| `b9` | `invokeinterface` | `NP`; interface dispatch of file 7 Section 5; a receiver that does not implement the interface raises `IncompatibleClassChangeError` (only possible through unchecked assignment of interface types, which the JVM verifier permits) | `NP` (itable search) `C` |
| `ba` | `invokedynamic` | file 11 Section 2; unknown bootstrap: `ERR_TRANSLATE_LOWERING_UNSUPPORTED` | `C` or the shape of file 11 |
| `bb` | `new` | `INIT(C)`; `C` `rt:new` with the class record; the result is `uninitialized` until `<init>` returns | `INIT` `C` |
| `bc` | `newarray` | `C` `rt:new` for the primitive array class; negative count: `NegativeArraySizeException` | `C` |
| `bd` | `anewarray` | as `newarray` with a reference array class | `C` |
| `be` | `arraylength` | `NP`; `gep.field.p`; `load.n i32` (immutable after publication) | `NP` `0x20_030000_01040007` `0x20_030000_01040000` |
| `bf` | `athrow` | `NP(ex)`; inside a protected range: `br` to the dispatch block with `ex`; else `resume ex` | `NP` `0x20_030000_00010049` or `0x20_030000_01040023` |
| `c0` | `checkcast` | `null` passes; type test of file 7 Section 5.4; failure: `ClassCastException` | `0x20_030000_00010013` `0x20_030000_01040020` (type test) |
| `c1` | `instanceof` | `null` gives 0; type test; result `zext i32` | `0x20_030000_00010013` `0x20_030000_01040020` (type test) |
| `c2` | `monitorenter` | `NP`; `C` `rt:monitor` (enter) | `NP` `0x20_130000_0001009B` |
| `c3` | `monitorexit` | `NP`; `C` `rt:monitor` (exit); `IllegalMonitorStateException` cannot occur in structured code | `NP` `0x20_130000_0001009B` |

## 9. Extended and reserved

| Op | Mnemonic | Lowering | Head words |
| :-: | :--- | :--- | :--- |
| `c4` | `wide` | decoder prefix for 16-bit local indices and `iinc` constants; no effect of its own | none |
| `c5` | `multianewarray` | evaluate all counts; any negative count raises `NegativeArraySizeException` before any allocation; nested loops of `rt:new`, stopping at the first zero count | `C` in loops |
| `c6` | `ifnull` | `icmp.eq` with `zero`; `brif` | `0x20_030000_00010013` `0x20_030000_01040020` |
| `c7` | `ifnonnull` | `icmp.ne`; `brif` | `0x20_030000_00010013` `0x20_030000_01040020` |
| `c8` | `goto_w` | as `goto` | `0x20_030000_00010049` (backward: `0x20_120000_01040032` first) |
| `c9` | `jsr_w` | refused, as `jsr` | refused |
| `ca` | `breakpoint` | reserved: a class file containing it is malformed | refused |
| `fe` | `impdep1` | reserved: malformed | refused |
| `ff` | `impdep2` | reserved: malformed | refused |

All other opcode values (`cb` to `fd`) are undefined: `ERR_TRANSLATE_JAVA_CLASS_FILE_MALFORMED`.

## 10. Required VBF features

`EH` (any `invoke`, `resume` or pad), `ATOMIC` (shared heap accesses, guards, volatile), `ASYNC` (`rt:monitor`, threads), `VMEM` (references are tier 2 pointers; tiers 1 to 5 require it), `POLY` (always), `VECTOR` only if a later optimizer vectorizes.
