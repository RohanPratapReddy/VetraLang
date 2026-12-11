; expect: ERR_LLVM_VOLATILE_ATOMIC_UNSUPPORTED
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

define i32 @f(ptr %p) {
  %r = load volatile i32, ptr %p, align 4
  ret i32 %r
}
