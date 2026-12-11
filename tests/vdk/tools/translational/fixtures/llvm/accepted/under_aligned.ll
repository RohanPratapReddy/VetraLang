; Loads and stores below the natural alignment of their type, at every offset in a buffer.
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

%half = type <{ i8, i64 }>

@room = internal global [128 x i8] zeroinitializer, align 16

define i32 @main() {
entry:
  br label %loop

loop:
  %i = phi i64 [ 0, %entry ], [ %next, %loop ]
  %h = phi i64 [ -3750763034362895579, %entry ], [ %h9, %loop ]
  %at = getelementptr i8, ptr @room, i64 %i
  store i64 %h, ptr %at, align 1
  %at2 = getelementptr i8, ptr %at, i64 3
  %w = trunc i64 %h to i32
  store i32 %w, ptr %at2, align 1
  %at3 = getelementptr i8, ptr %at, i64 5
  %s = trunc i64 %h to i16
  store i16 %s, ptr %at3, align 1
  %at4 = getelementptr i8, ptr %at, i64 9
  %d = sitofp i32 %w to double
  store double %d, ptr %at4, align 1
  %a = load i64, ptr %at, align 1
  %b = load i32, ptr %at2, align 2
  %c = load i16, ptr %at3, align 1
  %e = load double, ptr %at4, align 1
  %f = load i64, ptr %at2, align 4
  %pair = load %half, ptr %at2, align 1
  %g = extractvalue %half %pair, 1
  %h1 = mul i64 %h, 1099511628211
  %h2 = xor i64 %h1, %a
  %bw = sext i32 %b to i64
  %h3 = add i64 %h2, %bw
  %cw = sext i16 %c to i64
  %h4 = xor i64 %h3, %cw
  %ew = bitcast double %e to i64
  %h5 = add i64 %h4, %ew
  %h6 = mul i64 %h5, 1099511628211
  %h7 = xor i64 %h6, %f
  %h8 = add i64 %h7, %g
  %h9 = xor i64 %h8, %i
  %next = add i64 %i, 1
  %more = icmp ult i64 %next, 90
  br i1 %more, label %loop, label %done

done:
  %m = urem i64 %h9, 251
  %r = trunc i64 %m to i32
  ret i32 %r
}
