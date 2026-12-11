; expect: fixed point arithmetic above 32 bits
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

declare i64 @llvm.smul.fix.i64(i64, i64, i32 immarg)

define i64 @product(i64 %a, i64 %b) {
entry:
  %r = call i64 @llvm.smul.fix.i64(i64 %a, i64 %b, i32 8)
  ret i64 %r
}
