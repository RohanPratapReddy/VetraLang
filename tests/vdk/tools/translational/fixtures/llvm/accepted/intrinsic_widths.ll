; integer intrinsics: checked and saturating arithmetic, counting, byte reversal and funnel shifts, at machine widths, at widths that are no
; machine width, and at the corners of the 64 bit signed product
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

@seeds = global [14 x i64] [i64 0, i64 1, i64 -1, i64 2, i64 63, i64 -64, i64 4294967296, i64 -4294967296, i64 9223372036854775807, i64 -9223372036854775808, i64 3037000500, i64 1234567890123, i64 2147483647, i64 -2147483648]

declare { i33, i1 } @llvm.smul.with.overflow.i33(i33, i33)
declare { i33, i1 } @llvm.umul.with.overflow.i33(i33, i33)
declare { i7, i1 } @llvm.uadd.with.overflow.i7(i7, i7)
declare { i7, i1 } @llvm.ssub.with.overflow.i7(i7, i7)
declare { i63, i1 } @llvm.sadd.with.overflow.i63(i63, i63)
declare { i63, i1 } @llvm.usub.with.overflow.i63(i63, i63)
declare { i64, i1 } @llvm.smul.with.overflow.i64(i64, i64)
declare { i64, i1 } @llvm.umul.with.overflow.i64(i64, i64)
declare { i64, i1 } @llvm.sadd.with.overflow.i64(i64, i64)
declare { i64, i1 } @llvm.usub.with.overflow.i64(i64, i64)
declare { i32, i1 } @llvm.smul.with.overflow.i32(i32, i32)
declare { i32, i1 } @llvm.umul.with.overflow.i32(i32, i32)
declare { i8, i1 } @llvm.sadd.with.overflow.i8(i8, i8)
declare i17 @llvm.ctpop.i17(i17)
declare i64 @llvm.ctpop.i64(i64)
declare i24 @llvm.ctlz.i24(i24, i1)
declare i64 @llvm.ctlz.i64(i64, i1)
declare i24 @llvm.cttz.i24(i24, i1)
declare i64 @llvm.cttz.i64(i64, i1)
declare i16 @llvm.bswap.i16(i16)
declare i32 @llvm.bswap.i32(i32)
declare i64 @llvm.bswap.i64(i64)
declare i8 @llvm.fshl.i8(i8, i8, i8)
declare i13 @llvm.fshl.i13(i13, i13, i13)
declare i13 @llvm.fshr.i13(i13, i13, i13)
declare i64 @llvm.fshr.i64(i64, i64, i64)
declare i5 @llvm.sadd.sat.i5(i5, i5)
declare i5 @llvm.ssub.sat.i5(i5, i5)
declare i5 @llvm.uadd.sat.i5(i5, i5)
declare i5 @llvm.usub.sat.i5(i5, i5)
declare i64 @llvm.sadd.sat.i64(i64, i64)
declare i32 @llvm.ssub.sat.i32(i32, i32)
declare i64 @llvm.uadd.sat.i64(i64, i64)

@state = internal global i64 1469598103934665603

define internal void @mix(i64 %v) {
  %h = load i64, ptr @state
  %x = xor i64 %h, %v
  %m = mul i64 %x, 1099511628211
  store i64 %m, ptr @state
  ret void
}

define internal void @bit(i1 %b) {
  %v = zext i1 %b to i64
  call void @mix(i64 %v)
  ret void
}

define internal void @wide(i64 %a, i64 %b) {
  %v = call { i64, i1 } @llvm.smul.with.overflow.i64(i64 %a, i64 %b)
  %v0 = extractvalue { i64, i1 } %v, 0
  %v1 = extractvalue { i64, i1 } %v, 1
  call void @mix(i64 %v0)
  call void @bit(i1 %v1)
  %w = call { i64, i1 } @llvm.umul.with.overflow.i64(i64 %a, i64 %b)
  %w0 = extractvalue { i64, i1 } %w, 0
  %w1 = extractvalue { i64, i1 } %w, 1
  call void @mix(i64 %w0)
  call void @bit(i1 %w1)
  %x = call { i64, i1 } @llvm.sadd.with.overflow.i64(i64 %a, i64 %b)
  %x0 = extractvalue { i64, i1 } %x, 0
  %x1 = extractvalue { i64, i1 } %x, 1
  call void @mix(i64 %x0)
  call void @bit(i1 %x1)
  %y = call { i64, i1 } @llvm.usub.with.overflow.i64(i64 %a, i64 %b)
  %y0 = extractvalue { i64, i1 } %y, 0
  %y1 = extractvalue { i64, i1 } %y, 1
  call void @mix(i64 %y0)
  call void @bit(i1 %y1)
  %a32 = trunc i64 %a to i32
  %b32 = trunc i64 %b to i32
  %m = call { i32, i1 } @llvm.smul.with.overflow.i32(i32 %a32, i32 %b32)
  %m0 = extractvalue { i32, i1 } %m, 0
  %m1 = extractvalue { i32, i1 } %m, 1
  %m2 = sext i32 %m0 to i64
  call void @mix(i64 %m2)
  call void @bit(i1 %m1)
  %n = call { i32, i1 } @llvm.umul.with.overflow.i32(i32 %a32, i32 %b32)
  %n0 = extractvalue { i32, i1 } %n, 0
  %n1 = extractvalue { i32, i1 } %n, 1
  %n2 = zext i32 %n0 to i64
  call void @mix(i64 %n2)
  call void @bit(i1 %n1)
  %a8 = trunc i64 %a to i8
  %b8 = trunc i64 %b to i8
  %o = call { i8, i1 } @llvm.sadd.with.overflow.i8(i8 %a8, i8 %b8)
  %o0 = extractvalue { i8, i1 } %o, 0
  %o1 = extractvalue { i8, i1 } %o, 1
  %o2 = sext i8 %o0 to i64
  call void @mix(i64 %o2)
  call void @bit(i1 %o1)
  %p = call i64 @llvm.ctpop.i64(i64 %a)
  call void @mix(i64 %p)
  %q = call i64 @llvm.ctlz.i64(i64 %a, i1 false)
  call void @mix(i64 %q)
  %r = call i64 @llvm.cttz.i64(i64 %a, i1 false)
  call void @mix(i64 %r)
  %a16 = trunc i64 %a to i16
  %s = call i16 @llvm.bswap.i16(i16 %a16)
  %s2 = zext i16 %s to i64
  call void @mix(i64 %s2)
  %t = call i32 @llvm.bswap.i32(i32 %a32)
  %t2 = zext i32 %t to i64
  call void @mix(i64 %t2)
  %u = call i64 @llvm.bswap.i64(i64 %a)
  call void @mix(i64 %u)
  %c8 = xor i8 %a8, %b8
  %g = call i8 @llvm.fshl.i8(i8 %a8, i8 %b8, i8 %c8)
  %g2 = zext i8 %g to i64
  call void @mix(i64 %g2)
  %h = call i64 @llvm.fshr.i64(i64 %a, i64 %b, i64 %b)
  call void @mix(i64 %h)
  %i = call i64 @llvm.sadd.sat.i64(i64 %a, i64 %b)
  call void @mix(i64 %i)
  %j = call i32 @llvm.ssub.sat.i32(i32 %a32, i32 %b32)
  %j2 = sext i32 %j to i64
  call void @mix(i64 %j2)
  %k = call i64 @llvm.uadd.sat.i64(i64 %a, i64 %b)
  call void @mix(i64 %k)
  ret void
}

define internal void @narrow(i64 %a, i64 %b) {
  %a33 = trunc i64 %a to i33
  %b33 = trunc i64 %b to i33
  %p = call { i33, i1 } @llvm.smul.with.overflow.i33(i33 %a33, i33 %b33)
  %p0 = extractvalue { i33, i1 } %p, 0
  %p1 = extractvalue { i33, i1 } %p, 1
  %p2 = sext i33 %p0 to i64
  call void @mix(i64 %p2)
  call void @bit(i1 %p1)
  %q = call { i33, i1 } @llvm.umul.with.overflow.i33(i33 %a33, i33 %b33)
  %q0 = extractvalue { i33, i1 } %q, 0
  %q1 = extractvalue { i33, i1 } %q, 1
  %q2 = zext i33 %q0 to i64
  call void @mix(i64 %q2)
  call void @bit(i1 %q1)
  %a7 = trunc i64 %a to i7
  %b7 = trunc i64 %b to i7
  %r = call { i7, i1 } @llvm.uadd.with.overflow.i7(i7 %a7, i7 %b7)
  %r0 = extractvalue { i7, i1 } %r, 0
  %r1 = extractvalue { i7, i1 } %r, 1
  %r2 = zext i7 %r0 to i64
  call void @mix(i64 %r2)
  call void @bit(i1 %r1)
  %s = call { i7, i1 } @llvm.ssub.with.overflow.i7(i7 %a7, i7 %b7)
  %s0 = extractvalue { i7, i1 } %s, 0
  %s1 = extractvalue { i7, i1 } %s, 1
  %s2 = sext i7 %s0 to i64
  call void @mix(i64 %s2)
  call void @bit(i1 %s1)
  %a63 = trunc i64 %a to i63
  %b63 = trunc i64 %b to i63
  %t = call { i63, i1 } @llvm.sadd.with.overflow.i63(i63 %a63, i63 %b63)
  %t0 = extractvalue { i63, i1 } %t, 0
  %t1 = extractvalue { i63, i1 } %t, 1
  %t2 = sext i63 %t0 to i64
  call void @mix(i64 %t2)
  call void @bit(i1 %t1)
  %u = call { i63, i1 } @llvm.usub.with.overflow.i63(i63 %a63, i63 %b63)
  %u0 = extractvalue { i63, i1 } %u, 0
  %u1 = extractvalue { i63, i1 } %u, 1
  %u2 = zext i63 %u0 to i64
  call void @mix(i64 %u2)
  call void @bit(i1 %u1)
  %a17 = trunc i64 %a to i17
  %c = call i17 @llvm.ctpop.i17(i17 %a17)
  %c2 = zext i17 %c to i64
  call void @mix(i64 %c2)
  %a24 = trunc i64 %a to i24
  %d = call i24 @llvm.ctlz.i24(i24 %a24, i1 false)
  %d2 = zext i24 %d to i64
  call void @mix(i64 %d2)
  %e = call i24 @llvm.cttz.i24(i24 %a24, i1 false)
  %e2 = zext i24 %e to i64
  call void @mix(i64 %e2)
  %a13 = trunc i64 %a to i13
  %b13 = trunc i64 %b to i13
  %c13 = xor i13 %a13, %b13
  %f = call i13 @llvm.fshl.i13(i13 %a13, i13 %b13, i13 %c13)
  %f2 = zext i13 %f to i64
  call void @mix(i64 %f2)
  %g = call i13 @llvm.fshr.i13(i13 %a13, i13 %b13, i13 %c13)
  %g2 = zext i13 %g to i64
  call void @mix(i64 %g2)
  %a5 = trunc i64 %a to i5
  %b5 = trunc i64 %b to i5
  %h = call i5 @llvm.sadd.sat.i5(i5 %a5, i5 %b5)
  %h2 = sext i5 %h to i64
  call void @mix(i64 %h2)
  %i = call i5 @llvm.ssub.sat.i5(i5 %a5, i5 %b5)
  %i2 = sext i5 %i to i64
  call void @mix(i64 %i2)
  %j = call i5 @llvm.uadd.sat.i5(i5 %a5, i5 %b5)
  %j2 = zext i5 %j to i64
  call void @mix(i64 %j2)
  %k = call i5 @llvm.usub.sat.i5(i5 %a5, i5 %b5)
  %k2 = zext i5 %k to i64
  call void @mix(i64 %k2)
  ret void
}

define i32 @main() {
entry:
  br label %outer

outer:
  %i = phi i64 [ 0, %entry ], [ %in, %after ]
  br label %inner

inner:
  %j = phi i64 [ 0, %outer ], [ %jn, %inner ]
  %pa = getelementptr [14 x i64], ptr @seeds, i64 0, i64 %i
  %pb = getelementptr [14 x i64], ptr @seeds, i64 0, i64 %j
  %a = load i64, ptr %pa
  %b = load i64, ptr %pb
  call void @wide(i64 %a, i64 %b)
  call void @narrow(i64 %a, i64 %b)
  %jn = add i64 %j, 1
  %more = icmp ult i64 %jn, 14
  br i1 %more, label %inner, label %after

after:
  %in = add i64 %i, 1
  %again = icmp ult i64 %in, 14
  br i1 %again, label %outer, label %done

done:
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
