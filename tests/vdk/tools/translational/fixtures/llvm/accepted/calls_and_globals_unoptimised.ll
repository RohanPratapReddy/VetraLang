; ModuleID = 'calls_and_globals.c'
source_filename = "calls_and_globals.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

%struct.pt = type { i8, i64, double }

@msg = dso_local constant [6 x i8] c"hello\00", align 1
@table = internal global [5 x i32] [i32 3, i32 1, i32 4, i32 1, i32 5], align 16

; Function Attrs: noinline nounwind optnone uwtable
define dso_local i32 @fib(i32 noundef %0) #0 {
  %2 = alloca i32, align 4
  store i32 %0, ptr %2, align 4
  %3 = load i32, ptr %2, align 4
  %4 = icmp slt i32 %3, 2
  br i1 %4, label %5, label %7

5:                                                ; preds = %1
  %6 = load i32, ptr %2, align 4
  br label %15

7:                                                ; preds = %1
  %8 = load i32, ptr %2, align 4
  %9 = sub nsw i32 %8, 1
  %10 = call i32 @fib(i32 noundef %9)
  %11 = load i32, ptr %2, align 4
  %12 = sub nsw i32 %11, 2
  %13 = call i32 @fib(i32 noundef %12)
  %14 = add nsw i32 %10, %13
  br label %15

15:                                               ; preds = %7, %5
  %16 = phi i32 [ %6, %5 ], [ %14, %7 ]
  ret i32 %16
}

; Function Attrs: noinline nounwind optnone uwtable
define dso_local i32 @sum(ptr noundef %0, i32 noundef %1) #0 {
  %3 = alloca ptr, align 8
  %4 = alloca i32, align 4
  %5 = alloca i32, align 4
  %6 = alloca i32, align 4
  store ptr %0, ptr %3, align 8
  store i32 %1, ptr %4, align 4
  store i32 0, ptr %5, align 4
  store i32 0, ptr %6, align 4
  br label %7

7:                                                ; preds = %19, %2
  %8 = load i32, ptr %6, align 4
  %9 = load i32, ptr %4, align 4
  %10 = icmp slt i32 %8, %9
  br i1 %10, label %11, label %22

11:                                               ; preds = %7
  %12 = load ptr, ptr %3, align 8
  %13 = load i32, ptr %6, align 4
  %14 = sext i32 %13 to i64
  %15 = getelementptr inbounds i32, ptr %12, i64 %14
  %16 = load i32, ptr %15, align 4
  %17 = load i32, ptr %5, align 4
  %18 = add nsw i32 %17, %16
  store i32 %18, ptr %5, align 4
  br label %19

19:                                               ; preds = %11
  %20 = load i32, ptr %6, align 4
  %21 = add nsw i32 %20, 1
  store i32 %21, ptr %6, align 4
  br label %7, !llvm.loop !6

22:                                               ; preds = %7
  %23 = load i32, ptr %5, align 4
  ret i32 %23
}

; Function Attrs: noinline nounwind optnone uwtable
define dso_local double @mix(double noundef %0, i32 noundef %1) #0 {
  %3 = alloca double, align 8
  %4 = alloca i32, align 4
  %5 = alloca %struct.pt, align 8
  store double %0, ptr %3, align 8
  store i32 %1, ptr %4, align 4
  %6 = load i32, ptr %4, align 4
  %7 = sext i32 %6 to i64
  %8 = getelementptr inbounds nuw %struct.pt, ptr %5, i32 0, i32 1
  store i64 %7, ptr %8, align 8
  %9 = load double, ptr %3, align 8
  %10 = getelementptr inbounds nuw %struct.pt, ptr %5, i32 0, i32 2
  store double %9, ptr %10, align 8
  %11 = load i32, ptr %4, align 4
  %12 = srem i32 %11, 3
  %13 = icmp eq i32 %12, -1
  br i1 %13, label %14, label %18

14:                                               ; preds = %2
  %15 = getelementptr inbounds nuw %struct.pt, ptr %5, i32 0, i32 2
  %16 = load double, ptr %15, align 8
  %17 = fadd double %16, 1.000000e+00
  store double %17, ptr %15, align 8
  br label %18

18:                                               ; preds = %14, %2
  %19 = getelementptr inbounds nuw %struct.pt, ptr %5, i32 0, i32 2
  %20 = load double, ptr %19, align 8
  %21 = getelementptr inbounds nuw %struct.pt, ptr %5, i32 0, i32 1
  %22 = load i64, ptr %21, align 8
  %23 = sitofp i64 %22 to double
  %24 = fmul double %20, %23
  ret double %24
}

; Function Attrs: noinline nounwind optnone uwtable
define dso_local i32 @pick(i32 noundef %0) #0 {
  %2 = alloca i32, align 4
  %3 = alloca i32, align 4
  store i32 %0, ptr %3, align 4
  %4 = load i32, ptr %3, align 4
  switch i32 %4, label %8 [
    i32 0, label %5
    i32 1, label %6
    i32 7, label %7
  ]

5:                                                ; preds = %1
  store i32 10, ptr %2, align 4
  br label %11

6:                                                ; preds = %1
  store i32 20, ptr %2, align 4
  br label %11

7:                                                ; preds = %1
  store i32 70, ptr %2, align 4
  br label %11

8:                                                ; preds = %1
  %9 = load i32, ptr %3, align 4
  %10 = sub nsw i32 0, %9
  store i32 %10, ptr %2, align 4
  br label %11

11:                                               ; preds = %8, %7, %6, %5
  %12 = load i32, ptr %2, align 4
  ret i32 %12
}

; Function Attrs: noinline nounwind optnone uwtable
define dso_local zeroext i8 @u8(i32 noundef %0, i32 noundef %1) #0 {
  %3 = alloca i32, align 4
  %4 = alloca i32, align 4
  store i32 %0, ptr %3, align 4
  store i32 %1, ptr %4, align 4
  %5 = load i32, ptr %3, align 4
  %6 = load i32, ptr %4, align 4
  %7 = lshr i32 %5, %6
  %8 = load i32, ptr %3, align 4
  %9 = udiv i32 %8, 3
  %10 = xor i32 %7, %9
  %11 = load i32, ptr %3, align 4
  %12 = sdiv i32 %11, 7
  %13 = xor i32 %10, %12
  %14 = load i32, ptr %3, align 4
  %15 = urem i32 %14, 5
  %16 = xor i32 %13, %15
  %17 = trunc i32 %16 to i8
  ret i8 %17
}

; Function Attrs: noinline nounwind optnone uwtable
define dso_local i32 @conv(double noundef %0) #0 {
  %2 = alloca double, align 8
  store double %0, ptr %2, align 8
  %3 = load double, ptr %2, align 8
  %4 = fptosi double %3 to i32
  %5 = load double, ptr %2, align 8
  %6 = fmul double %5, 2.000000e+00
  %7 = fptoui double %6 to i32
  %8 = add nsw i32 %4, %7
  %9 = load i8, ptr getelementptr inbounds ([6 x i8], ptr @msg, i64 0, i64 1), align 1
  %10 = sext i8 %9 to i32
  %11 = add nsw i32 %8, %10
  ret i32 %11
}

; Function Attrs: noinline nounwind optnone uwtable
define dso_local i32 @main() #0 {
  %1 = alloca i32, align 4
  %2 = alloca i32, align 4
  store i32 0, ptr %1, align 4
  %3 = call i32 @fib(i32 noundef 10)
  %4 = call i32 @sum(ptr noundef @table, i32 noundef 5)
  %5 = add nsw i32 %3, %4
  %6 = call i32 @pick(i32 noundef 7)
  %7 = add nsw i32 %5, %6
  %8 = call i32 @pick(i32 noundef -3)
  %9 = add nsw i32 %7, %8
  %10 = call double @mix(double noundef 2.500000e+00, i32 noundef -4)
  %11 = fptosi double %10 to i32
  %12 = add nsw i32 %9, %11
  %13 = call zeroext i8 @u8(i32 noundef 200, i32 noundef 1)
  %14 = zext i8 %13 to i32
  %15 = add nsw i32 %12, %14
  %16 = call i32 @conv(double noundef 3.700000e+00)
  %17 = add nsw i32 %15, %16
  store i32 %17, ptr %2, align 4
  %18 = load i32, ptr %2, align 4
  %19 = and i32 %18, 127
  ret i32 %19
}

attributes #0 = { noinline nounwind optnone uwtable "frame-pointer"="all" "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }

!llvm.module.flags = !{!0, !1, !2, !3, !4}
!llvm.ident = !{!5}

!0 = !{i32 1, !"wchar_size", i32 4}
!1 = !{i32 8, !"PIC Level", i32 2}
!2 = !{i32 7, !"PIE Level", i32 2}
!3 = !{i32 7, !"uwtable", i32 2}
!4 = !{i32 7, !"frame-pointer", i32 2}
!5 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!6 = distinct !{!6, !7}
!7 = !{!"llvm.loop.mustprogress"}
