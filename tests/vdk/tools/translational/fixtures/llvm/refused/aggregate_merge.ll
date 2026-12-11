; expect: ERR_LLVM_IR_INVALID
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

define i64 @pick(i1 %c) {
entry:
  %other = insertvalue { i32, i32 } zeroinitializer, i32 3, 0
  br i1 %c, label %one, label %done

one:
  br label %done

done:
  %p = phi { i64, i64 } [ zeroinitializer, %entry ], [ %other, %one ]
  %r = extractvalue { i64, i64 } %p, 1
  ret i64 %r
}
