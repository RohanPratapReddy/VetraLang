; ModuleID = 'static_addresses.c'
source_filename = "static_addresses.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

%struct.node = type { i32, ptr, ptr }

@cells = internal global [8 x i32] [i32 1, i32 2, i32 3, i32 4, i32 5, i32 6, i32 7, i32 8], align 16
@third = dso_local global ptr getelementptr (i8, ptr @cells, i64 8), align 8
@past = dso_local global ptr getelementptr (i8, ptr @cells, i64 32), align 8
@middle = dso_local global ptr getelementptr (i8, ptr @cells, i64 16), align 8
@start = dso_local global ptr @cells, align 8
@nothing = dso_local global ptr null, align 8
@field = dso_local global ptr @c, align 8
@.str = private unnamed_addr constant [4 x i8] c"one\00", align 1
@.str.1 = private unnamed_addr constant [4 x i8] c"two\00", align 1
@.str.2 = private unnamed_addr constant [6 x i8] c"three\00", align 1
@words = dso_local global [3 x ptr] [ptr @.str, ptr @.str.1, ptr @.str.2], align 16
@.str.3 = private unnamed_addr constant [7 x i8] c"abcdef\00", align 1
@letter = dso_local global ptr getelementptr (i8, ptr @.str.3, i64 2), align 8
@main.cursor = internal global ptr getelementptr (i8, ptr @cells, i64 4), align 8
@.str.4 = private unnamed_addr constant [6 x i8] c"third\00", align 1
@c = internal global { i32, [4 x i8], ptr, ptr } { i32 3, [4 x i8] zeroinitializer, ptr null, ptr @.str.4 }, align 8
@.str.6 = private unnamed_addr constant [6 x i8] c"first\00", align 1
@a = internal global { i32, [4 x i8], ptr, ptr } { i32 1, [4 x i8] zeroinitializer, ptr @b, ptr @.str.6 }, align 8
@.str.8 = private unnamed_addr constant [7 x i8] c"second\00", align 1
@b = internal global { i32, [4 x i8], ptr, ptr } { i32 2, [4 x i8] zeroinitializer, ptr @c, ptr @.str.8 }, align 8

; Function Attrs: noinline nounwind optnone uwtable
define dso_local i32 @main() #0 {
  %1 = alloca i32, align 4
  %2 = alloca i32, align 4
  %3 = alloca i32, align 4
  store i32 0, ptr %1, align 4
  %4 = call i32 @sum_list()
  store i32 %4, ptr %2, align 4
  %5 = load i32, ptr %2, align 4
  %6 = mul nsw i32 %5, 7
  %7 = load ptr, ptr @third, align 8
  %8 = load i32, ptr %7, align 4
  %9 = add nsw i32 %6, %8
  %10 = load ptr, ptr @past, align 8
  %11 = load ptr, ptr @start, align 8
  %12 = ptrtoint ptr %10 to i64
  %13 = ptrtoint ptr %11 to i64
  %14 = sub i64 %12, %13
  %15 = sdiv exact i64 %14, 4
  %16 = trunc i64 %15 to i32
  %17 = add nsw i32 %9, %16
  %18 = load ptr, ptr @middle, align 8
  %19 = load i32, ptr %18, align 4
  %20 = add nsw i32 %17, %19
  %21 = load ptr, ptr @field, align 8
  %22 = load i32, ptr %21, align 4
  %23 = add nsw i32 %20, %22
  %24 = load ptr, ptr @main.cursor, align 8
  %25 = getelementptr inbounds nuw i32, ptr %24, i32 1
  store ptr %25, ptr @main.cursor, align 8
  %26 = load i32, ptr %24, align 4
  %27 = add nsw i32 %23, %26
  store i32 %27, ptr %2, align 4
  %28 = load ptr, ptr @main.cursor, align 8
  %29 = load i32, ptr %28, align 4
  %30 = load ptr, ptr @letter, align 8
  %31 = getelementptr inbounds i8, ptr %30, i64 0
  %32 = load i8, ptr %31, align 1
  %33 = sext i8 %32 to i32
  %34 = add nsw i32 %29, %33
  %35 = load i32, ptr %2, align 4
  %36 = add nsw i32 %35, %34
  store i32 %36, ptr %2, align 4
  store i32 0, ptr %3, align 4
  br label %37

37:                                               ; preds = %51, %0
  %38 = load i32, ptr %3, align 4
  %39 = icmp slt i32 %38, 3
  br i1 %39, label %40, label %54

40:                                               ; preds = %37
  %41 = load i32, ptr %2, align 4
  %42 = mul nsw i32 %41, 3
  %43 = load i32, ptr %3, align 4
  %44 = sext i32 %43 to i64
  %45 = getelementptr inbounds [3 x ptr], ptr @words, i64 0, i64 %44
  %46 = load ptr, ptr %45, align 8
  %47 = getelementptr inbounds i8, ptr %46, i64 1
  %48 = load i8, ptr %47, align 1
  %49 = sext i8 %48 to i32
  %50 = add nsw i32 %42, %49
  store i32 %50, ptr %2, align 4
  br label %51

51:                                               ; preds = %40
  %52 = load i32, ptr %3, align 4
  %53 = add nsw i32 %52, 1
  store i32 %53, ptr %3, align 4
  br label %37, !llvm.loop !6

54:                                               ; preds = %37
  %55 = load ptr, ptr @third, align 8
  store i32 40, ptr %55, align 4
  %56 = load i32, ptr getelementptr inbounds ([8 x i32], ptr @cells, i64 0, i64 2), align 8
  %57 = load i32, ptr %2, align 4
  %58 = add nsw i32 %57, %56
  store i32 %58, ptr %2, align 4
  %59 = load i32, ptr %2, align 4
  %60 = srem i32 %59, 251
  ret i32 %60
}

; Function Attrs: noinline nounwind optnone uwtable
define internal i32 @sum_list() #0 {
  %1 = alloca i32, align 4
  %2 = alloca ptr, align 8
  store i32 0, ptr %1, align 4
  store ptr @a, ptr %2, align 8
  br label %3

3:                                                ; preds = %21, %0
  %4 = load ptr, ptr %2, align 8
  %5 = icmp ne ptr %4, null
  br i1 %5, label %6, label %25

6:                                                ; preds = %3
  %7 = load i32, ptr %1, align 4
  %8 = mul nsw i32 %7, 10
  %9 = load ptr, ptr %2, align 8
  %10 = getelementptr inbounds nuw %struct.node, ptr %9, i32 0, i32 0
  %11 = load i32, ptr %10, align 8
  %12 = add nsw i32 %8, %11
  store i32 %12, ptr %1, align 4
  %13 = load ptr, ptr %2, align 8
  %14 = getelementptr inbounds nuw %struct.node, ptr %13, i32 0, i32 2
  %15 = load ptr, ptr %14, align 8
  %16 = getelementptr inbounds i8, ptr %15, i64 0
  %17 = load i8, ptr %16, align 1
  %18 = sext i8 %17 to i32
  %19 = load i32, ptr %1, align 4
  %20 = add nsw i32 %19, %18
  store i32 %20, ptr %1, align 4
  br label %21

21:                                               ; preds = %6
  %22 = load ptr, ptr %2, align 8
  %23 = getelementptr inbounds nuw %struct.node, ptr %22, i32 0, i32 1
  %24 = load ptr, ptr %23, align 8
  store ptr %24, ptr %2, align 8
  br label %3, !llvm.loop !8

25:                                               ; preds = %3
  %26 = load i32, ptr %1, align 4
  ret i32 %26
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
