; Integers of widths that no machine type has: every operation, signed and unsigned, folded into one number.
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

@seeds = internal global [6 x i64] [i64 0, i64 -1, i64 4294967295, i64 4294967296, i64 -81985529216486896, i64 6917529027641081857]

define internal i64 @fold(i64 %h, i64 %v) {
  %1 = mul i64 %h, 1099511628211
  %2 = xor i64 %1, %v
  ret i64 %2
}

define internal i33 @next(i33 %x) {
  %1 = mul i33 %x, 5
  %2 = add i33 %1, 4294967295
  ret i33 %2
}

define internal i64 @mix(i64 %h0, i64 %seed, i64 %round) {
  %a = trunc i64 %seed to i33
  %r = trunc i64 %round to i33
  %b0 = mul i33 %r, -1234567
  %b = xor i33 %b0, %a
  %sum = add i33 %a, %b
  %s1 = zext i33 %sum to i64
  %h1 = call i64 @fold(i64 %h0, i64 %s1)
  %dif = sub i33 %a, %b
  %s2 = sext i33 %dif to i64
  %h2 = call i64 @fold(i64 %h1, i64 %s2)
  %prd = mul i33 %a, %b
  %s3 = zext i33 %prd to i64
  %h3 = call i64 @fold(i64 %h2, i64 %s3)
  %odd = or i33 %b, 1
  %ud = udiv i33 %a, %odd
  %ur = urem i33 %a, %odd
  %s4 = zext i33 %ud to i64
  %s5 = zext i33 %ur to i64
  %h4 = call i64 @fold(i64 %h3, i64 %s4)
  %h5 = call i64 @fold(i64 %h4, i64 %s5)
  %low = and i33 %b, 1023
  %pos = or i33 %low, 1
  %sd = sdiv i33 %a, %pos
  %sr = srem i33 %a, %pos
  %s6 = sext i33 %sd to i64
  %s7 = sext i33 %sr to i64
  %h6 = call i64 @fold(i64 %h5, i64 %s6)
  %h7 = call i64 @fold(i64 %h6, i64 %s7)
  %by = urem i33 %r, 33
  %sl = shl i33 %a, %by
  %lr = lshr i33 %a, %by
  %ar = ashr i33 %a, %by
  %s8 = zext i33 %sl to i64
  %s9 = zext i33 %lr to i64
  %s10 = sext i33 %ar to i64
  %h8 = call i64 @fold(i64 %h7, i64 %s8)
  %h9 = call i64 @fold(i64 %h8, i64 %s9)
  %h10 = call i64 @fold(i64 %h9, i64 %s10)
  %c1 = icmp ult i33 %a, %b
  %c2 = icmp slt i33 %a, %b
  %c3 = icmp ugt i33 %sum, %prd
  %c4 = icmp sgt i33 %sum, %prd
  %c5 = icmp eq i33 %sum, %dif
  %z1 = zext i1 %c1 to i64
  %z2 = zext i1 %c2 to i64
  %z3 = zext i1 %c3 to i64
  %z4 = zext i1 %c4 to i64
  %z5 = zext i1 %c5 to i64
  %h11 = call i64 @fold(i64 %h10, i64 %z1)
  %h12 = call i64 @fold(i64 %h11, i64 %z2)
  %h13 = call i64 @fold(i64 %h12, i64 %z3)
  %h14 = call i64 @fold(i64 %h13, i64 %z4)
  %h15 = call i64 @fold(i64 %h14, i64 %z5)
  %mx = call i33 @llvm.umax.i33(i33 %a, i33 %b)
  %mn = call i33 @llvm.smin.i33(i33 %a, i33 %b)
  %ab = call i33 @llvm.abs.i33(i33 %dif, i1 false)
  %s11 = zext i33 %mx to i64
  %s12 = sext i33 %mn to i64
  %s13 = zext i33 %ab to i64
  %h16 = call i64 @fold(i64 %h15, i64 %s11)
  %h17 = call i64 @fold(i64 %h16, i64 %s12)
  %h18 = call i64 @fold(i64 %h17, i64 %s13)
  %t24 = trunc i33 %prd to i24
  %t3 = trunc i33 %prd to i3
  %t2 = trunc i24 %t24 to i2
  %t32 = trunc i33 %prd to i32
  %w63 = sext i33 %a to i63
  %q63 = mul i63 %w63, %w63
  %u63 = lshr i63 %q63, 17
  %f63 = uitofp i63 %q63 to double
  %g33 = sitofp i33 %a to double
  %j33 = uitofp i33 %a to double
  %fs = fadd double %f63, %g33
  %ft = fadd double %fs, %j33
  %bits = bitcast double %ft to i64
  %s14 = zext i24 %t24 to i64
  %s15 = sext i3 %t3 to i64
  %s16 = zext i2 %t2 to i64
  %s17 = sext i32 %t32 to i64
  %s18 = zext i63 %u63 to i64
  %h19 = call i64 @fold(i64 %h18, i64 %s14)
  %h20 = call i64 @fold(i64 %h19, i64 %s15)
  %h21 = call i64 @fold(i64 %h20, i64 %s16)
  %h22 = call i64 @fold(i64 %h21, i64 %s17)
  %h23 = call i64 @fold(i64 %h22, i64 %s18)
  %h24 = call i64 @fold(i64 %h23, i64 %bits)
  %back = zext i24 %t24 to i40
  %wide = sext i3 %t3 to i17
  %s19 = zext i40 %back to i64
  %s20 = zext i17 %wide to i64
  %h25 = call i64 @fold(i64 %h24, i64 %s19)
  %h26 = call i64 @fold(i64 %h25, i64 %s20)
  %as = inttoptr i33 %a to ptr
  %n = ptrtoint ptr %as to i48
  %s21 = zext i48 %n to i64
  %h27 = call i64 @fold(i64 %h26, i64 %s21)
  switch i3 %t3, label %other [
    i3 -4, label %least
    i3 3, label %most
    i3 -1, label %all
  ]

least:
  br label %done

most:
  br label %done

all:
  br label %done

other:
  br label %done

done:
  %k = phi i33 [ -4294967296, %least ], [ 4294967295, %most ], [ -1, %all ], [ %prd, %other ]
  %s22 = sext i33 %k to i64
  %h28 = call i64 @fold(i64 %h27, i64 %s22)
  ret i64 %h28
}

define i32 @main() {
entry:
  br label %outer

outer:
  %i = phi i64 [ 0, %entry ], [ %i2, %latch ]
  %h = phi i64 [ -3750763034362895579, %entry ], [ %h3, %latch ]
  %at = getelementptr [6 x i64], ptr @seeds, i64 0, i64 %i
  %seed = load i64, ptr %at, align 8
  br label %inner

inner:
  %j = phi i64 [ 0, %outer ], [ %j2, %inner ]
  %h1 = phi i64 [ %h, %outer ], [ %h2, %inner ]
  %x = phi i33 [ 1, %outer ], [ %x2, %inner ]
  %wx = sext i33 %x to i64
  %s = add i64 %seed, %wx
  %h2 = call i64 @mix(i64 %h1, i64 %s, i64 %j)
  %x2 = call i33 @next(i33 %x)
  %j2 = add i64 %j, 1
  %more = icmp ult i64 %j2, 40
  br i1 %more, label %inner, label %latch

latch:
  %h3 = phi i64 [ %h2, %inner ]
  %i2 = add i64 %i, 1
  %again = icmp ult i64 %i2, 6
  br i1 %again, label %outer, label %end

end:
  %m = urem i64 %h3, 251
  %out = trunc i64 %m to i32
  ret i32 %out
}

declare i33 @llvm.umax.i33(i33, i33)
declare i33 @llvm.smin.i33(i33, i33)
declare i33 @llvm.abs.i33(i33, i1 immarg)
