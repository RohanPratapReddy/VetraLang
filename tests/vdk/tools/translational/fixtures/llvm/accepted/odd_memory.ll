; integers of odd widths in memory (globals, allocations, address steps, members of a structure, loads and stores of 1 to 8 bytes), the
; bytes they leave behind, bit order reversal and saturating left shifts
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

%mixed = type { i24, i8, i40, i7, [3 x i17] }

@table = global [4 x i24] [i24 1, i24 -2, i24 8388607, i24 -8388608]
@record = global %mixed { i24 -5, i8 7, i40 -123456789, i7 -3, [3 x i17] [i17 -1, i17 2, i17 -3] }
@state = internal global i64 1469598103934665603

declare i8 @llvm.bitreverse.i8(i8)
declare i13 @llvm.bitreverse.i13(i13)
declare i32 @llvm.bitreverse.i32(i32)
declare i64 @llvm.bitreverse.i64(i64)
declare i8 @llvm.sshl.sat.i8(i8, i8)
declare i11 @llvm.sshl.sat.i11(i11, i11)
declare i64 @llvm.sshl.sat.i64(i64, i64)
declare i32 @llvm.ushl.sat.i32(i32, i32)
declare i11 @llvm.ushl.sat.i11(i11, i11)
declare i64 @llvm.ushl.sat.i64(i64, i64)

define internal void @mix(i64 %v) {
  %h = load i64, ptr @state
  %x = xor i64 %h, %v
  %m = mul i64 %x, 1099511628211
  store i64 %m, ptr @state
  ret void
}

define internal void @bytes(ptr %at, i64 %n) {
entry:
  br label %next

next:
  %i = phi i64 [ 0, %entry ], [ %j, %next ]
  %p = getelementptr i8, ptr %at, i64 %i
  %b = load i8, ptr %p
  %w = zext i8 %b to i64
  call void @mix(i64 %w)
  %j = add i64 %i, 1
  %more = icmp ult i64 %j, %n
  br i1 %more, label %next, label %done

done:
  ret void
}

define internal void @records() {
  %local = alloca %mixed, align 8
  call void @llvm.memset.p0.i64(ptr %local, i8 -1, i64 32, i1 false)
  %p0 = getelementptr %mixed, ptr @record, i64 0, i32 0
  %a = load i24, ptr %p0
  %a2 = sext i24 %a to i64
  call void @mix(i64 %a2)
  %p2 = getelementptr %mixed, ptr @record, i64 0, i32 2
  %b = load i40, ptr %p2
  %b2 = sext i40 %b to i64
  call void @mix(i64 %b2)
  %p3 = getelementptr %mixed, ptr @record, i64 0, i32 3
  %c = load i7, ptr %p3
  %c2 = sext i7 %c to i64
  call void @mix(i64 %c2)
  %p4 = getelementptr %mixed, ptr @record, i64 0, i32 4, i64 2
  %d = load i17, ptr %p4
  %d2 = zext i17 %d to i64
  call void @mix(i64 %d2)
  %q0 = getelementptr %mixed, ptr %local, i64 0, i32 0
  store i24 %a, ptr %q0
  %q2 = getelementptr %mixed, ptr %local, i64 0, i32 2
  store i40 %b, ptr %q2
  %q3 = getelementptr %mixed, ptr %local, i64 0, i32 3
  store i7 %c, ptr %q3
  %q4 = getelementptr %mixed, ptr %local, i64 0, i32 4, i64 1
  store i17 %d, ptr %q4, align 1
  %again = load i24, ptr %q0
  %again2 = zext i24 %again to i64
  call void @mix(i64 %again2)
  call void @bytes(ptr %local, i64 3)
  call void @bytes(ptr %q2, i64 5)
  call void @bytes(ptr %q3, i64 1)
  call void @bytes(ptr %q4, i64 3)
  ret void
}

declare void @llvm.memset.p0.i64(ptr, i8, i64, i1)

define internal void @values(i64 %v) {
  %room = alloca [2 x i64], align 8
  store i64 -1, ptr %room
  %v33 = trunc i64 %v to i33
  store i33 %v33, ptr %room
  %w = load i64, ptr %room
  %low = and i64 %w, 1099511627775
  call void @mix(i64 %low)
  %r33 = load i33, ptr %room
  %s33 = sext i33 %r33 to i64
  call void @mix(i64 %s33)
  %odd = getelementptr i8, ptr %room, i64 3
  %v57 = trunc i64 %v to i57
  store i57 %v57, ptr %odd, align 1
  %r57 = load i57, ptr %odd, align 1
  %s57 = sext i57 %r57 to i64
  call void @mix(i64 %s57)
  %v8 = trunc i64 %v to i8
  %e = call i8 @llvm.bitreverse.i8(i8 %v8)
  %e2 = zext i8 %e to i64
  call void @mix(i64 %e2)
  %v13 = trunc i64 %v to i13
  %f = call i13 @llvm.bitreverse.i13(i13 %v13)
  %f2 = zext i13 %f to i64
  call void @mix(i64 %f2)
  %v32 = trunc i64 %v to i32
  %g = call i32 @llvm.bitreverse.i32(i32 %v32)
  %g2 = zext i32 %g to i64
  call void @mix(i64 %g2)
  %h = call i64 @llvm.bitreverse.i64(i64 %v)
  call void @mix(i64 %h)
  br label %shift

shift:
  %s = phi i64 [ 0, %0 ], [ %t, %shift ]
  %s8 = trunc i64 %s to i8
  %s8m = and i8 %s8, 7
  %i = call i8 @llvm.sshl.sat.i8(i8 %v8, i8 %s8m)
  %i2 = sext i8 %i to i64
  call void @mix(i64 %i2)
  %v11 = trunc i64 %v to i11
  %s11 = trunc i64 %s to i11
  %s11m = urem i11 %s11, 11
  %j = call i11 @llvm.sshl.sat.i11(i11 %v11, i11 %s11m)
  %j2 = sext i11 %j to i64
  call void @mix(i64 %j2)
  %k = call i11 @llvm.ushl.sat.i11(i11 %v11, i11 %s11m)
  %k2 = zext i11 %k to i64
  call void @mix(i64 %k2)
  %s32 = trunc i64 %s to i32
  %s32m = and i32 %s32, 31
  %l = call i32 @llvm.ushl.sat.i32(i32 %v32, i32 %s32m)
  %l2 = zext i32 %l to i64
  call void @mix(i64 %l2)
  %s64 = and i64 %s, 63
  %m = call i64 @llvm.sshl.sat.i64(i64 %v, i64 %s64)
  call void @mix(i64 %m)
  %n = call i64 @llvm.ushl.sat.i64(i64 %v, i64 %s64)
  call void @mix(i64 %n)
  %t = add i64 %s, 1
  %more = icmp ult i64 %t, 64
  br i1 %more, label %shift, label %done

done:
  ret void
}

@seeds = global [8 x i64] [i64 0, i64 1, i64 -1, i64 5, i64 -600, i64 4294967295, i64 9223372036854775807, i64 81985529216486895]

define i32 @main() {
entry:
  call void @records()
  br label %each

each:
  %i = phi i64 [ 0, %entry ], [ %j, %each ]
  %p = getelementptr [8 x i64], ptr @seeds, i64 0, i64 %i
  %v = load i64, ptr %p
  call void @values(i64 %v)
  %k = urem i64 %i, 4
  %q = getelementptr [4 x i24], ptr @table, i64 0, i64 %k
  %e = load i24, ptr %q
  %e2 = sext i24 %e to i64
  call void @mix(i64 %e2)
  %w = trunc i64 %v to i24
  store i24 %w, ptr %q
  %j = add i64 %i, 1
  %more = icmp ult i64 %j, 8
  br i1 %more, label %each, label %done

done:
  call void @bytes(ptr @record, i64 3)
  %h = load i64, ptr @state
  %h1 = lshr i64 %h, 32
  %h2 = xor i64 %h, %h1
  %h3 = lshr i64 %h2, 16
  %h4 = xor i64 %h2, %h3
  %h5 = lshr i64 %h4, 8
  %h6 = xor i64 %h4, %h5
  %low = trunc i64 %h6 to i32
  %out = and i32 %low, 255
  ret i32 %out
}
