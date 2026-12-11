; expect: ERR_LLVM_TYPE_UNSUPPORTED
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

define i64 @keep(i64 %a) {
  %1 = alloca i72, align 16
  %2 = zext i64 %a to i72
  store i72 %2, ptr %1, align 16
  %3 = load i64, ptr %1, align 8
  ret i64 %3
}
