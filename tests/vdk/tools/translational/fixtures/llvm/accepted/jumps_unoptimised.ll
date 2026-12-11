; ModuleID = 'jumps.c'
source_filename = "jumps.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

; Function Attrs: noinline nounwind optnone uwtable
define dso_local i32 @main() #0 {
  %1 = alloca i32, align 4
  %2 = alloca i32, align 4
  %3 = alloca i32, align 4
  store i32 0, ptr %1, align 4
  store i32 0, ptr %2, align 4
  store i32 1, ptr %3, align 4
  br label %4

4:                                                ; preds = %49, %0
  %5 = load i32, ptr %3, align 4
  %6 = icmp slt i32 %5, 14
  br i1 %6, label %7, label %52

7:                                                ; preds = %4
  %8 = load i32, ptr %2, align 4
  %9 = mul i32 %8, 31
  %10 = load i32, ptr %3, align 4
  %11 = call i32 @duff(i32 noundef %10)
  %12 = add i32 %9, %11
  store i32 %12, ptr %2, align 4
  %13 = load i32, ptr %2, align 4
  %14 = mul i32 %13, 31
  %15 = load i32, ptr %3, align 4
  %16 = call i32 @retry(i32 noundef %15)
  %17 = add i32 %14, %16
  store i32 %17, ptr %2, align 4
  %18 = load i32, ptr %2, align 4
  %19 = mul i32 %18, 31
  %20 = load i32, ptr %3, align 4
  %21 = sub nsw i32 %20, 3
  %22 = call i32 @forward(i32 noundef %21)
  %23 = add i32 %19, %22
  store i32 %23, ptr %2, align 4
  %24 = load i32, ptr %2, align 4
  %25 = mul i32 %24, 31
  %26 = load i32, ptr %3, align 4
  %27 = srem i32 %26, 5
  %28 = call i32 @into_loop(i32 noundef %27)
  %29 = add i32 %25, %28
  store i32 %29, ptr %2, align 4
  %30 = load i32, ptr %2, align 4
  %31 = mul i32 %30, 31
  %32 = load i32, ptr %3, align 4
  %33 = srem i32 %32, 7
  %34 = call i32 @dead_block(i32 noundef %33)
  %35 = add i32 %31, %34
  store i32 %35, ptr %2, align 4
  %36 = load i32, ptr %2, align 4
  %37 = mul i32 %36, 31
  %38 = load i32, ptr %3, align 4
  %39 = srem i32 %38, 5
  %40 = load i32, ptr %3, align 4
  %41 = srem i32 %40, 7
  %42 = call i32 @nested_switch(i32 noundef %39, i32 noundef %41)
  %43 = add i32 %37, %42
  store i32 %43, ptr %2, align 4
  %44 = load i32, ptr %2, align 4
  %45 = mul i32 %44, 31
  %46 = load i32, ptr %3, align 4
  %47 = call i32 @unreachable_label(i32 noundef %46)
  %48 = add i32 %45, %47
  store i32 %48, ptr %2, align 4
  br label %49

49:                                               ; preds = %7
  %50 = load i32, ptr %3, align 4
  %51 = add nsw i32 %50, 1
  store i32 %51, ptr %3, align 4
  br label %4, !llvm.loop !6

52:                                               ; preds = %4
  %53 = load i32, ptr %2, align 4
  %54 = urem i32 %53, 251
  ret i32 %54
}

; Function Attrs: noinline nounwind optnone uwtable
define internal i32 @duff(i32 noundef %0) #0 {
  %2 = alloca i32, align 4
  %3 = alloca i32, align 4
  store i32 %0, ptr %2, align 4
  store i32 0, ptr %3, align 4
  %4 = load i32, ptr %2, align 4
  %5 = and i32 %4, 3
  switch i32 %5, label %24 [
    i32 0, label %6
    i32 3, label %10
    i32 2, label %13
    i32 1, label %16
  ]

6:                                                ; preds = %1
  br label %7

7:                                                ; preds = %19, %6
  %8 = load i32, ptr %3, align 4
  %9 = add nsw i32 %8, 4
  store i32 %9, ptr %3, align 4
  br label %10

10:                                               ; preds = %1, %7
  %11 = load i32, ptr %3, align 4
  %12 = add nsw i32 %11, 3
  store i32 %12, ptr %3, align 4
  br label %13

13:                                               ; preds = %1, %10
  %14 = load i32, ptr %3, align 4
  %15 = add nsw i32 %14, 2
  store i32 %15, ptr %3, align 4
  br label %16

16:                                               ; preds = %1, %13
  %17 = load i32, ptr %3, align 4
  %18 = add nsw i32 %17, 1
  store i32 %18, ptr %3, align 4
  br label %19

19:                                               ; preds = %16
  %20 = load i32, ptr %2, align 4
  %21 = sub nsw i32 %20, 4
  store i32 %21, ptr %2, align 4
  %22 = icmp sgt i32 %21, 0
  br i1 %22, label %7, label %23, !llvm.loop !8

23:                                               ; preds = %19
  br label %24

24:                                               ; preds = %23, %1
  %25 = load i32, ptr %3, align 4
  ret i32 %25
}

; Function Attrs: noinline nounwind optnone uwtable
define internal i32 @retry(i32 noundef %0) #0 {
  %2 = alloca i32, align 4
  %3 = alloca i32, align 4
  store i32 %0, ptr %2, align 4
  store i32 0, ptr %3, align 4
  br label %4

4:                                                ; preds = %9, %1
  %5 = load i32, ptr %3, align 4
  %6 = add nsw i32 %5, 1
  store i32 %6, ptr %3, align 4
  %7 = load i32, ptr %2, align 4
  %8 = icmp sgt i32 %7, 3
  br i1 %8, label %9, label %12

9:                                                ; preds = %4
  %10 = load i32, ptr %2, align 4
  %11 = sub nsw i32 %10, 3
  store i32 %11, ptr %2, align 4
  br label %4

12:                                               ; preds = %4
  %13 = load i32, ptr %3, align 4
  %14 = mul nsw i32 %13, 10
  %15 = load i32, ptr %2, align 4
  %16 = add nsw i32 %14, %15
  ret i32 %16
}

; Function Attrs: noinline nounwind optnone uwtable
define internal i32 @forward(i32 noundef %0) #0 {
  %2 = alloca i32, align 4
  %3 = alloca i32, align 4
  %4 = alloca i32, align 4
  %5 = alloca i32, align 4
  store i32 %0, ptr %3, align 4
  store i32 1, ptr %4, align 4
  %6 = load i32, ptr %3, align 4
  %7 = icmp slt i32 %6, 0
  br i1 %7, label %8, label %9

8:                                                ; preds = %1
  br label %28

9:                                                ; preds = %1
  store i32 0, ptr %5, align 4
  br label %10

10:                                               ; preds = %22, %9
  %11 = load i32, ptr %5, align 4
  %12 = load i32, ptr %3, align 4
  %13 = icmp slt i32 %11, %12
  br i1 %13, label %14, label %25

14:                                               ; preds = %10
  %15 = load i32, ptr %5, align 4
  %16 = load i32, ptr %4, align 4
  %17 = add nsw i32 %16, %15
  store i32 %17, ptr %4, align 4
  %18 = load i32, ptr %4, align 4
  %19 = icmp sgt i32 %18, 40
  br i1 %19, label %20, label %21

20:                                               ; preds = %14
  br label %26

21:                                               ; preds = %14
  br label %22

22:                                               ; preds = %21
  %23 = load i32, ptr %5, align 4
  %24 = add nsw i32 %23, 1
  store i32 %24, ptr %5, align 4
  br label %10, !llvm.loop !9

25:                                               ; preds = %10
  br label %26

26:                                               ; preds = %25, %20
  %27 = load i32, ptr %4, align 4
  store i32 %27, ptr %2, align 4
  br label %31

28:                                               ; preds = %8
  %29 = load i32, ptr %4, align 4
  %30 = sub nsw i32 0, %29
  store i32 %30, ptr %2, align 4
  br label %31

31:                                               ; preds = %28, %26
  %32 = load i32, ptr %2, align 4
  ret i32 %32
}

; Function Attrs: noinline nounwind optnone uwtable
define internal i32 @into_loop(i32 noundef %0) #0 {
  %2 = alloca i32, align 4
  %3 = alloca i32, align 4
  %4 = alloca i32, align 4
  store i32 %0, ptr %2, align 4
  store i32 0, ptr %3, align 4
  store i32 0, ptr %4, align 4
  br label %13

5:                                                ; No predecessors!
  br label %6

6:                                                ; preds = %13, %5
  %7 = load i32, ptr %3, align 4
  %8 = load i32, ptr %2, align 4
  %9 = icmp slt i32 %7, %8
  br i1 %9, label %10, label %19

10:                                               ; preds = %6
  %11 = load i32, ptr %4, align 4
  %12 = add nsw i32 %11, 100
  store i32 %12, ptr %4, align 4
  br label %13

13:                                               ; preds = %10, %1
  %14 = load i32, ptr %3, align 4
  %15 = load i32, ptr %4, align 4
  %16 = add nsw i32 %15, %14
  store i32 %16, ptr %4, align 4
  %17 = load i32, ptr %3, align 4
  %18 = add nsw i32 %17, 1
  store i32 %18, ptr %3, align 4
  br label %6, !llvm.loop !10

19:                                               ; preds = %6
  %20 = load i32, ptr %4, align 4
  ret i32 %20
}

; Function Attrs: noinline nounwind optnone uwtable
define internal i32 @dead_block(i32 noundef %0) #0 {
  %2 = alloca i32, align 4
  %3 = alloca i32, align 4
  %4 = alloca i32, align 4
  %5 = alloca i32, align 4
  store i32 %0, ptr %3, align 4
  %6 = load i32, ptr %3, align 4
  switch i32 %6, label %21 [
    i32 0, label %7
    i32 5, label %8
    i32 1, label %9
    i32 2, label %15
  ]

7:                                                ; preds = %1
  store i32 7, ptr %2, align 4
  br label %23

8:                                                ; preds = %1
  store i32 9, ptr %2, align 4
  br label %23

9:                                                ; preds = %1
  %10 = load i32, ptr %3, align 4
  %11 = add nsw i32 %10, 1
  store i32 %11, ptr %5, align 4
  %12 = load i32, ptr %5, align 4
  %13 = icmp ne i32 %12, 0
  br i1 %13, label %14, label %20

14:                                               ; preds = %9
  br label %15

15:                                               ; preds = %1, %14
  %16 = load i32, ptr %3, align 4
  %17 = icmp eq i32 %16, 2
  %18 = zext i1 %17 to i32
  %19 = add nsw i32 11, %18
  store i32 %19, ptr %2, align 4
  br label %23

20:                                               ; preds = %9
  store i32 13, ptr %2, align 4
  br label %23

21:                                               ; preds = %1
  br label %22

22:                                               ; preds = %21
  store i32 3, ptr %2, align 4
  br label %23

23:                                               ; preds = %22, %20, %15, %8, %7
  %24 = load i32, ptr %2, align 4
  ret i32 %24
}

; Function Attrs: noinline nounwind optnone uwtable
define internal i32 @nested_switch(i32 noundef %0, i32 noundef %1) #0 {
  %3 = alloca i32, align 4
  %4 = alloca i32, align 4
  %5 = alloca i32, align 4
  %6 = alloca i32, align 4
  store i32 %0, ptr %4, align 4
  store i32 %1, ptr %5, align 4
  %7 = load i32, ptr %4, align 4
  %8 = load i32, ptr %5, align 4
  %9 = add nsw i32 %7, %8
  store i32 %9, ptr %6, align 4
  %10 = load i32, ptr %4, align 4
  switch i32 %10, label %33 [
    i32 1, label %11
    i32 2, label %15
    i32 3, label %22
  ]

11:                                               ; preds = %2
  %12 = load i32, ptr %5, align 4
  switch i32 %12, label %14 [
    i32 1, label %13
  ]

13:                                               ; preds = %11
  store i32 11, ptr %3, align 4
  br label %38

14:                                               ; preds = %11
  br label %34

15:                                               ; preds = %2
  store i32 0, ptr %6, align 4
  br label %16

16:                                               ; preds = %29, %15
  %17 = load i32, ptr %6, align 4
  %18 = load i32, ptr %5, align 4
  %19 = icmp eq i32 %17, %18
  br i1 %19, label %20, label %21

20:                                               ; preds = %16
  br label %32

21:                                               ; preds = %16
  br label %22

22:                                               ; preds = %2, %21
  %23 = load i32, ptr %6, align 4
  %24 = icmp sgt i32 %23, 4
  br i1 %24, label %25, label %28

25:                                               ; preds = %22
  %26 = load i32, ptr %6, align 4
  %27 = add nsw i32 50, %26
  store i32 %27, ptr %3, align 4
  br label %38

28:                                               ; preds = %22
  br label %29

29:                                               ; preds = %28
  %30 = load i32, ptr %6, align 4
  %31 = add nsw i32 %30, 1
  store i32 %31, ptr %6, align 4
  br label %16

32:                                               ; preds = %20
  store i32 20, ptr %3, align 4
  br label %38

33:                                               ; preds = %2
  br label %34

34:                                               ; preds = %33, %14
  %35 = load i32, ptr %4, align 4
  %36 = load i32, ptr %5, align 4
  %37 = add nsw i32 %35, %36
  store i32 %37, ptr %3, align 4
  br label %38

38:                                               ; preds = %34, %32, %25, %13
  %39 = load i32, ptr %3, align 4
  ret i32 %39
}

; Function Attrs: noinline nounwind optnone uwtable
define internal i32 @unreachable_label(i32 noundef %0) #0 {
  %2 = alloca i32, align 4
  %3 = alloca i32, align 4
  store i32 %0, ptr %3, align 4
  %4 = load i32, ptr %3, align 4
  store i32 %4, ptr %2, align 4
  br label %13

5:                                                ; preds = %10
  %6 = load i32, ptr %3, align 4
  %7 = add nsw i32 %6, 1
  store i32 %7, ptr %3, align 4
  %8 = load i32, ptr %3, align 4
  %9 = icmp slt i32 %8, 5
  br i1 %9, label %10, label %11

10:                                               ; preds = %5
  br label %5

11:                                               ; preds = %5
  %12 = load i32, ptr %3, align 4
  store i32 %12, ptr %2, align 4
  br label %13

13:                                               ; preds = %11, %1
  %14 = load i32, ptr %2, align 4
  ret i32 %14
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
!8 = distinct !{!8, !7}
!9 = distinct !{!9, !7}
!10 = distinct !{!10, !7}
