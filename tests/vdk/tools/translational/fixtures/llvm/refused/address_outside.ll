; expect: ERR_LLVM_CONSTANT_UNSUPPORTED
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

@a = global i32 1
@p = global ptr getelementptr (i8, ptr @a, i64 400)
