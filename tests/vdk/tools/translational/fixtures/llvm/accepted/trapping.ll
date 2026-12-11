; A program that ends in the trapping instruction after some work.
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

@limit = internal global i32 25

define i32 @main() {
entry:
  %n = load i32, ptr @limit, align 4
  br label %loop

loop:
  %i = phi i32 [ 0, %entry ], [ %j, %loop ]
  %j = add i32 %i, 1
  %more = icmp slt i32 %j, %n
  br i1 %more, label %loop, label %out

out:
  %big = icmp sgt i32 %j, 10
  br i1 %big, label %stop, label %fine

stop:
  call void @llvm.trap()
  unreachable

fine:
  ret i32 0
}

declare void @llvm.trap() noreturn nounwind
