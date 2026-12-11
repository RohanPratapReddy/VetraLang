; expect: ERR_LLVM_ABI_SHAPE_UNSUPPORTED
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

%struct.pair = type { i64, i64 }

define i64 @first(ptr byval(%struct.pair) align 8 %0) {
  %2 = load i64, ptr %0, align 8
  ret i64 %2
}

define i64 @use() {
  %1 = alloca %struct.pair, align 8
  %2 = call i64 @first(ptr %1)
  ret i64 %2
}
