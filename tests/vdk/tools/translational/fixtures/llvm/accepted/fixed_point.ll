; fixed point products, plain and saturating, at 8, 12, 16 and 32 bits; operands come from external globals so nothing is folded
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@seed = global i32 -1234567, align 4
@other = global i32 2000000011, align 4

declare i32 @llvm.smul.fix.i32(i32, i32, i32 immarg)
declare i32 @llvm.umul.fix.i32(i32, i32, i32 immarg)
declare i32 @llvm.smul.fix.sat.i32(i32, i32, i32 immarg)
declare i32 @llvm.umul.fix.sat.i32(i32, i32, i32 immarg)
declare i16 @llvm.smul.fix.sat.i16(i16, i16, i32 immarg)
declare i8 @llvm.umul.fix.sat.i8(i8, i8, i32 immarg)
declare i12 @llvm.smul.fix.i12(i12, i12, i32 immarg)
declare i12 @llvm.smul.fix.sat.i12(i12, i12, i32 immarg)

define internal i64 @round(i32 %a, i32 %b, i64 %acc) {
entry:
  %s = call i32 @llvm.smul.fix.i32(i32 %a, i32 %b, i32 31)
  %u = call i32 @llvm.umul.fix.i32(i32 %a, i32 %b, i32 32)
  %ss = call i32 @llvm.smul.fix.sat.i32(i32 %a, i32 %b, i32 7)
  %us = call i32 @llvm.umul.fix.sat.i32(i32 %a, i32 %b, i32 9)
  %a16 = trunc i32 %a to i16
  %b16 = trunc i32 %b to i16
  %h = call i16 @llvm.smul.fix.sat.i16(i16 %a16, i16 %b16, i32 4)
  %a8 = trunc i32 %a to i8
  %b8 = trunc i32 %b to i8
  %e = call i8 @llvm.umul.fix.sat.i8(i8 %a8, i8 %b8, i32 3)
  %a12 = trunc i32 %a to i12
  %b12 = trunc i32 %b to i12
  %o = call i12 @llvm.smul.fix.i12(i12 %a12, i12 %b12, i32 11)
  %os = call i12 @llvm.smul.fix.sat.i12(i12 %a12, i12 %b12, i32 2)
  %w1 = zext i32 %s to i64
  %w2 = zext i32 %u to i64
  %w3 = zext i32 %ss to i64
  %w4 = zext i32 %us to i64
  %w5 = sext i16 %h to i64
  %w6 = zext i8 %e to i64
  %w7 = sext i12 %o to i64
  %w8 = sext i12 %os to i64
  %m0 = mul i64 %acc, 1099511628211
  %x1 = xor i64 %m0, %w1
  %m1 = mul i64 %x1, 1099511628211
  %x2 = xor i64 %m1, %w2
  %m2 = mul i64 %x2, 1099511628211
  %x3 = xor i64 %m2, %w3
  %m3 = mul i64 %x3, 1099511628211
  %x4 = xor i64 %m3, %w4
  %m4 = mul i64 %x4, 1099511628211
  %x5 = xor i64 %m4, %w5
  %m5 = mul i64 %x5, 1099511628211
  %x6 = xor i64 %m5, %w6
  %m6 = mul i64 %x6, 1099511628211
  %x7 = xor i64 %m6, %w7
  %m7 = mul i64 %x7, 1099511628211
  %x8 = xor i64 %m7, %w8
  ret i64 %x8
}

define i32 @main() {
entry:
  %first = load i32, ptr @seed, align 4
  %second = load i32, ptr @other, align 4
  br label %loop

loop:
  %i = phi i32 [ 0, %entry ], [ %next, %loop ]
  %a = phi i32 [ %first, %entry ], [ %a2, %loop ]
  %b = phi i32 [ %second, %entry ], [ %b2, %loop ]
  %acc = phi i64 [ 14695981039, %entry ], [ %acc2, %loop ]
  %acc2 = call i64 @round(i32 %a, i32 %b, i64 %acc)
  %am = mul i32 %a, 1664525
  %a2 = add i32 %am, 1013904223
  %bm = mul i32 %b, 22695477
  %b2 = add i32 %bm, 1
  %next = add i32 %i, 1
  %more = icmp ult i32 %next, 20000
  br i1 %more, label %loop, label %done

done:
  %low = call i64 @round(i32 -2147483648, i32 -2147483648, i64 %acc2)
  %rem = urem i64 %low, 251
  %code = trunc i64 %rem to i32
  ret i32 %code
}
