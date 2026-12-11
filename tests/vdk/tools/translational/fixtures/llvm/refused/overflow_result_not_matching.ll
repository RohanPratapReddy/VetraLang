; expect: ERR_LLVM_TYPE_UNSUPPORTED
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

declare { i32, i32 } @llvm.sadd.with.overflow.i32(i32, i32)

define i32 @sum(i32 %a) {
  %1 = call { i32, i32 } @llvm.sadd.with.overflow.i32(i32 %a, i32 1)
  %2 = extractvalue { i32, i32 } %1, 0
  ret i32 %2
}
