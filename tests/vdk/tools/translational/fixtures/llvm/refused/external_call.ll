; expect: ERR_LLVM_SYMBOL_UNRESOLVED
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

declare i32 @puts(ptr)
define i32 @f(ptr %p) {
  %r = call i32 @puts(ptr %p)
  ret i32 %r
}
