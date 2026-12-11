target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

@tab = internal constant [4 x i32] [i32 5, i32 -6, i32 7, i32 -8], align 16
@cell = internal global { i8, i64 } { i8 3, i64 -9 }, align 8

define internal i32 @ops(i32 %a, i32 %b) {
entry:
  %s = srem i32 %a, %b
  %u = urem i32 %a, %b
  %d = sdiv i32 %a, %b
  %v = udiv i32 %a, %b
  %l = lshr i32 %a, 3
  %r = ashr i32 %a, 3
  %x = xor i32 %s, %u
  %y = add i32 %x, %d
  %z = add i32 %y, %v
  %w = xor i32 %z, %l
  %q = add i32 %w, %r
  %c1 = icmp slt i32 %a, %b
  %c2 = icmp ult i32 %a, %b
  %b1 = xor i1 %c1, %c2
  %b2 = icmp slt i1 %c1, %c2
  %b3 = icmp ugt i1 %c1, %c2
  %n = select i1 %b1, i32 11, i32 13
  %e1 = zext i1 %b2 to i32
  %e2 = sext i1 %b3 to i32
  %t = trunc i32 %a to i1
  %e3 = zext i1 %t to i32
  %t8 = trunc i32 %a to i8
  %s8 = sext i8 %t8 to i32
  %z8 = zext i8 %t8 to i32
  %m1 = add i32 %q, %n
  %m2 = add i32 %m1, %e1
  %m3 = add i32 %m2, %e2
  %m4 = add i32 %m3, %e3
  %m5 = mul i32 %m4, %s8
  %m6 = add i32 %m5, %z8
  ret i32 %m6
}

define internal i32 @floating(double %a, double %b) {
  %nan = fdiv double 0.000000e+00, 0.000000e+00
  %c1 = fcmp ueq double %a, %b
  %c2 = fcmp one double %a, %nan
  %c3 = fcmp ord double %a, %b
  %c4 = fcmp uno double %nan, %b
  %c5 = fcmp ult double %a, %b
  %c6 = fcmp uge double %nan, %b
  %e1 = zext i1 %c1 to i32
  %e2 = zext i1 %c2 to i32
  %e3 = zext i1 %c3 to i32
  %e4 = zext i1 %c4 to i32
  %e5 = zext i1 %c5 to i32
  %e6 = zext i1 %c6 to i32
  %s1 = shl i32 %e2, 1
  %s2 = shl i32 %e3, 2
  %s3 = shl i32 %e4, 3
  %s4 = shl i32 %e5, 4
  %s5 = shl i32 %e6, 5
  %o1 = or i32 %e1, %s1
  %o2 = or i32 %o1, %s2
  %o3 = or i32 %o2, %s3
  %o4 = or i32 %o3, %s4
  %o5 = or i32 %o4, %s5
  %f = fptrunc double %a to float
  %g = fpext float %f to double
  %h = fneg double %g
  %i = fptosi double %h to i32
  %j = uitofp i32 %o5 to double
  %k = fadd double %j, 0x3FF8000000000000
  %n = fptoui double %k to i8
  %nz = zext i8 %n to i32
  %bits = bitcast float %f to i32
  %hi = lshr i32 %bits, 24
  %r1 = add i32 %i, %nz
  %r2 = add i32 %r1, %hi
  ret i32 %r2
}

define internal i32 @flow(i32 %n) {
entry:
  br label %head
head:
  %i = phi i32 [ 0, %entry ], [ %next, %step ]
  %a = phi i32 [ 1, %entry ], [ %b, %step ]
  %b = phi i32 [ 2, %entry ], [ %a, %step ]
  %acc = phi i32 [ 0, %entry ], [ %acc2, %step ]
  %done = icmp sge i32 %i, %n
  br i1 %done, label %out, label %body
body:
  %m = and i32 %i, 3
  switch i32 %m, label %other [
    i32 0, label %zero
    i32 2, label %two
  ]
zero:
  br label %step
two:
  br label %step
other:
  br label %step
step:
  %add = phi i32 [ %a, %zero ], [ %b, %two ], [ 7, %other ]
  %acc2 = add i32 %acc, %add
  %next = add i32 %i, 1
  br label %head
out:
  %p = getelementptr inbounds [4 x i32], ptr @tab, i64 0, i64 3
  %t = load i32, ptr %p, align 4
  %cp = load i64, ptr getelementptr inbounds ({ i8, i64 }, ptr @cell, i32 0, i32 1), align 8
  %ct = trunc i64 %cp to i32
  %k = sext i32 %n to i64
  %j = and i64 %k, 3
  %q = getelementptr i32, ptr @tab, i64 %j
  %tj = load i32, ptr %q, align 4
  %s1 = add i32 %acc, %t
  %s2 = add i32 %s1, %ct
  %s3 = add i32 %s2, %tj
  %s4 = mul i32 %s3, 10
  %s5 = add i32 %s4, %a
  ret i32 %s5
}

declare i32 @llvm.smax.i32(i32, i32)
declare i32 @llvm.umin.i32(i32, i32)
declare i32 @llvm.abs.i32(i32, i1)
declare void @llvm.memset.p0.i64(ptr, i8, i64, i1)
declare void @llvm.memcpy.p0.p0.i64(ptr, ptr, i64, i1)

define i32 @main() {
  %buf = alloca [8 x i32], align 16
  call void @llvm.memset.p0.i64(ptr %buf, i8 3, i64 32, i1 false)
  call void @llvm.memcpy.p0.p0.i64(ptr %buf, ptr @tab, i64 12, i1 false)
  %p = getelementptr [8 x i32], ptr %buf, i64 0, i64 7
  %v = load i32, ptr %p, align 4
  %r1 = call i32 @ops(i32 -1234567, i32 891)
  %r2 = call i32 @ops(i32 77, i32 -5)
  %r3 = call i32 @floating(double -3.750000e+00, double 2.000000e+00)
  %r4 = call i32 @floating(double 1.000000e+10, double 1.000000e+10)
  %r5 = call i32 @flow(i32 13)
  %r6 = call i32 @llvm.smax.i32(i32 %r1, i32 %r2)
  %r7 = call i32 @llvm.umin.i32(i32 %r1, i32 100)
  %r8 = call i32 @llvm.abs.i32(i32 -42, i1 true)
  %pi = ptrtoint ptr %buf to i64
  %pk = inttoptr i64 %pi to ptr
  %w = load i32, ptr %pk, align 4
  %h1 = mul i32 %r1, 31
  %h2 = add i32 %h1, %r2
  %h3 = mul i32 %h2, 31
  %h4 = add i32 %h3, %r3
  %h5 = mul i32 %h4, 31
  %h6 = add i32 %h5, %r4
  %h7 = mul i32 %h6, 31
  %h8 = add i32 %h7, %r5
  %h9 = add i32 %h8, %r6
  %h10 = add i32 %h9, %r7
  %h11 = add i32 %h10, %r8
  %h12 = add i32 %h11, %v
  %h13 = add i32 %h12, %w
  %m = urem i32 %h13, 251
  ret i32 %m
}
