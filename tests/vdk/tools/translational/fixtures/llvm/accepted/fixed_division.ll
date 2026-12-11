; fixed point quotients, plain and saturating, at 8, 12, 16 and 32 bits; operands come from external globals so nothing is folded, the
; divisors are made odd, and the plain forms get dividends small enough for the quotient to fit
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

@seed = global i32 -1234567, align 4
@other = global i32 2000000011, align 4

declare i32 @llvm.sdiv.fix.i32(i32, i32, i32 immarg)
declare i32 @llvm.udiv.fix.i32(i32, i32, i32 immarg)
declare i32 @llvm.sdiv.fix.sat.i32(i32, i32, i32 immarg)
declare i32 @llvm.udiv.fix.sat.i32(i32, i32, i32 immarg)
declare i16 @llvm.sdiv.fix.sat.i16(i16, i16, i32 immarg)
declare i8 @llvm.udiv.fix.sat.i8(i8, i8, i32 immarg)
declare i12 @llvm.sdiv.fix.i12(i12, i12, i32 immarg)
declare i12 @llvm.sdiv.fix.sat.i12(i12, i12, i32 immarg)

define internal i64 @mix(i64 %h, i64 %v) {
  %m = mul i64 %h, 1099511628211
  %x = xor i64 %m, %v
  ret i64 %x
}

define internal i64 @round(i32 %a, i32 %b, i64 %acc) {
entry:
  %odd = or i32 %b, 1
  %small = ashr i32 %a, 16
  %short = lshr i32 %a, 16
  %by = lshr i32 %b, 9
  %near = or i32 %by, 1
  %s = call i32 @llvm.sdiv.fix.i32(i32 %small, i32 %odd, i32 8)
  %s2 = call i32 @llvm.sdiv.fix.i32(i32 %small, i32 %near, i32 14)
  %u = call i32 @llvm.udiv.fix.i32(i32 %short, i32 %near, i32 15)
  %ss = call i32 @llvm.sdiv.fix.sat.i32(i32 %a, i32 %odd, i32 31)
  %ss2 = call i32 @llvm.sdiv.fix.sat.i32(i32 %a, i32 %near, i32 0)
  %us = call i32 @llvm.udiv.fix.sat.i32(i32 %a, i32 %odd, i32 32)
  %us2 = call i32 @llvm.udiv.fix.sat.i32(i32 %a, i32 %near, i32 11)
  %a16 = trunc i32 %a to i16
  %b16 = trunc i32 %odd to i16
  %h = call i16 @llvm.sdiv.fix.sat.i16(i16 %a16, i16 %b16, i32 4)
  %a8 = trunc i32 %a to i8
  %b8 = trunc i32 %odd to i8
  %e = call i8 @llvm.udiv.fix.sat.i8(i8 %a8, i8 %b8, i32 3)
  %a12 = trunc i32 %a to i12
  %b12 = trunc i32 %odd to i12
  %tiny = ashr i12 %a12, 6
  %o = call i12 @llvm.sdiv.fix.i12(i12 %tiny, i12 %b12, i32 5)
  %os = call i12 @llvm.sdiv.fix.sat.i12(i12 %a12, i12 %b12, i32 9)
  %w1 = zext i32 %s to i64
  %h1 = call i64 @mix(i64 %acc, i64 %w1)
  %w2 = zext i32 %s2 to i64
  %h2 = call i64 @mix(i64 %h1, i64 %w2)
  %w3 = zext i32 %u to i64
  %h3 = call i64 @mix(i64 %h2, i64 %w3)
  %w4 = zext i32 %ss to i64
  %h4 = call i64 @mix(i64 %h3, i64 %w4)
  %w5 = zext i32 %ss2 to i64
  %h5 = call i64 @mix(i64 %h4, i64 %w5)
  %w6 = zext i32 %us to i64
  %h6 = call i64 @mix(i64 %h5, i64 %w6)
  %w7 = zext i32 %us2 to i64
  %h7 = call i64 @mix(i64 %h6, i64 %w7)
  %w8 = sext i16 %h to i64
  %h8 = call i64 @mix(i64 %h7, i64 %w8)
  %w9 = zext i8 %e to i64
  %h9 = call i64 @mix(i64 %h8, i64 %w9)
  %w10 = sext i12 %o to i64
  %h10 = call i64 @mix(i64 %h9, i64 %w10)
  %w11 = sext i12 %os to i64
  %h11 = call i64 @mix(i64 %h10, i64 %w11)
  ret i64 %h11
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
  %edge = call i64 @round(i32 -2147483648, i32 -1, i64 %acc2)
  %exact = call i64 @round(i32 -393216, i32 3, i64 %edge)
  %rem = urem i64 %exact, 251
  %code = trunc i64 %rem to i32
  ret i32 %code
}
