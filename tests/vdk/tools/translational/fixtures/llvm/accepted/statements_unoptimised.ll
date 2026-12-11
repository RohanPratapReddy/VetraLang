; ModuleID = 'statements.c'
source_filename = "statements.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

%struct.point = type { i32, i32 }
%union.anon = type { i32 }
%struct.box = type { [8 x i8], %struct.point, %struct.point, i64, i8, %union.anon }

@grid = dso_local global [3 x [4 x i32]] [[4 x i32] [i32 1, i32 2, i32 3, i32 4], [4 x i32] [i32 5, i32 6, i32 0, i32 0], [4 x i32] [i32 9, i32 0, i32 0, i32 0]], align 16
@counter = dso_local global i32 0, align 4
@boxes = internal global [2 x { [8 x i8], %struct.point, %struct.point, i64, i8, [3 x i8], %union.anon }] [{ [8 x i8], %struct.point, %struct.point, i64, i8, [3 x i8], %union.anon } { [8 x i8] c"one\00\00\00\00\00", %struct.point { i32 1, i32 2 }, %struct.point { i32 5, i32 9 }, i64 0, i8 3, [3 x i8] zeroinitializer, %union.anon { i32 7 } }, { [8 x i8], %struct.point, %struct.point, i64, i8, [3 x i8], %union.anon } { [8 x i8] c"two\00\00\00\00\00", %struct.point { i32 -4, i32 -4 }, %struct.point { i32 4, i32 4 }, i64 0, i8 -6, [3 x i8] zeroinitializer, %union.anon zeroinitializer }], align 16
@text = internal constant [18 x i8] c"hello, world\0A\09\22x\22\00", align 16
@__const.pointers.local = private unnamed_addr constant [4 x i8] c"abc\00", align 1
@__const.pointers.arr = private unnamed_addr constant [6 x i32] [i32 4, i32 5, i32 0, i32 0, i32 0, i32 0], align 16
@__const.pointers.a = private unnamed_addr constant %struct.point { i32 1, i32 2 }, align 4
@next.n = internal global i32 10, align 4

; Function Attrs: noinline nounwind optnone uwtable
define dso_local i32 @main(i32 noundef %0, ptr noundef %1) #0 {
  %3 = alloca i32, align 4
  %4 = alloca i32, align 4
  %5 = alloca ptr, align 8
  %6 = alloca i64, align 8
  %7 = alloca i32, align 4
  store i32 0, ptr %3, align 4
  store i32 %0, ptr %4, align 4
  store ptr %1, ptr %5, align 8
  store i64 17, ptr %6, align 8
  call void @area(ptr noundef @boxes)
  call void @area(ptr noundef getelementptr inbounds ([2 x %struct.box], ptr @boxes, i64 0, i64 1))
  %8 = load i64, ptr %6, align 8
  %9 = mul i64 %8, 31
  %10 = load i64, ptr getelementptr inbounds nuw (%struct.box, ptr @boxes, i32 0, i32 3), align 8
  %11 = add i64 %9, %10
  store i64 %11, ptr %6, align 8
  %12 = load i64, ptr %6, align 8
  %13 = mul i64 %12, 31
  %14 = load i64, ptr getelementptr inbounds nuw (%struct.box, ptr getelementptr inbounds ([2 x %struct.box], ptr @boxes, i64 0, i64 1), i32 0, i32 3), align 8
  %15 = add i64 %13, %14
  store i64 %15, ptr %6, align 8
  %16 = load i64, ptr %6, align 8
  %17 = mul i64 %16, 31
  %18 = load i8, ptr getelementptr inbounds nuw (%struct.box, ptr getelementptr inbounds ([2 x %struct.box], ptr @boxes, i64 0, i64 1), i32 0, i32 4), align 8
  %19 = zext i8 %18 to i64
  %20 = add i64 %17, %19
  store i64 %20, ptr %6, align 8
  %21 = load i64, ptr %6, align 8
  %22 = mul i64 %21, 31
  %23 = load i32, ptr getelementptr inbounds nuw (%struct.box, ptr @boxes, i32 0, i32 5), align 4
  %24 = sext i32 %23 to i64
  %25 = add i64 %22, %24
  store i64 %25, ptr %6, align 8
  %26 = load i64, ptr %6, align 8
  %27 = mul i64 %26, 31
  %28 = load i8, ptr getelementptr inbounds ([8 x i8], ptr @boxes, i64 0, i64 2), align 2
  %29 = sext i8 %28 to i64
  %30 = add i64 %27, %29
  store i64 %30, ptr %6, align 8
  store i32 -4, ptr %7, align 4
  br label %31

31:                                               ; preds = %41, %2
  %32 = load i32, ptr %7, align 4
  %33 = icmp slt i32 %32, 8
  br i1 %33, label %34, label %44

34:                                               ; preds = %31
  %35 = load i64, ptr %6, align 8
  %36 = mul i64 %35, 31
  %37 = load i32, ptr %7, align 4
  %38 = call i32 @classify(i32 noundef %37)
  %39 = sext i32 %38 to i64
  %40 = add i64 %36, %39
  store i64 %40, ptr %6, align 8
  br label %41

41:                                               ; preds = %34
  %42 = load i32, ptr %7, align 4
  %43 = add nsw i32 %42, 1
  store i32 %43, ptr %7, align 4
  br label %31, !llvm.loop !6

44:                                               ; preds = %31
  %45 = load i64, ptr %6, align 8
  %46 = mul i64 %45, 31
  %47 = call i32 @classify(i32 noundef 101)
  %48 = sext i32 %47 to i64
  %49 = add i64 %46, %48
  store i64 %49, ptr %6, align 8
  %50 = load i64, ptr %6, align 8
  %51 = mul i64 %50, 31
  %52 = call i32 @loops(i32 noundef 30)
  %53 = sext i32 %52 to i64
  %54 = add i64 %51, %53
  store i64 %54, ptr %6, align 8
  %55 = load i64, ptr %6, align 8
  %56 = mul i64 %55, 31
  %57 = call i32 @loops(i32 noundef 0)
  %58 = sext i32 %57 to i64
  %59 = add i64 %56, %58
  store i64 %59, ptr %6, align 8
  %60 = load i64, ptr %6, align 8
  %61 = mul i64 %60, 31
  %62 = call i32 @sides(i32 noundef -1)
  %63 = sext i32 %62 to i64
  %64 = add i64 %61, %63
  store i64 %64, ptr %6, align 8
  %65 = load i64, ptr %6, align 8
  %66 = mul i64 %65, 31
  %67 = call i32 @sides(i32 noundef 0)
  %68 = sext i32 %67 to i64
  %69 = add i64 %66, %68
  store i64 %69, ptr %6, align 8
  %70 = load i64, ptr %6, align 8
  %71 = mul i64 %70, 31
  %72 = call i32 @sides(i32 noundef 3)
  %73 = sext i32 %72 to i64
  %74 = add i64 %71, %73
  store i64 %74, ptr %6, align 8
  %75 = load i64, ptr %6, align 8
  %76 = mul i64 %75, 31
  %77 = call i32 @sides(i32 noundef 9)
  %78 = sext i32 %77 to i64
  %79 = add i64 %76, %78
  store i64 %79, ptr %6, align 8
  %80 = load i64, ptr %6, align 8
  %81 = mul i64 %80, 31
  %82 = call i64 @pointers()
  %83 = add i64 %81, %82
  store i64 %83, ptr %6, align 8
  %84 = load i64, ptr %6, align 8
  %85 = mul i64 %84, 31
  %86 = call i64 @numbers(i32 noundef 12345, i32 noundef -294967296)
  %87 = add i64 %85, %86
  store i64 %87, ptr %6, align 8
  %88 = load i64, ptr %6, align 8
  %89 = mul i64 %88, 31
  %90 = call i64 @numbers(i32 noundef -77, i32 noundef 5)
  %91 = add i64 %89, %90
  store i64 %91, ptr %6, align 8
  %92 = call i32 @next()
  %93 = load i64, ptr %6, align 8
  %94 = mul i64 %93, 31
  %95 = call i32 @next()
  %96 = sext i32 %95 to i64
  %97 = add i64 %94, %96
  store i64 %97, ptr %6, align 8
  %98 = load i64, ptr %6, align 8
  %99 = mul i64 %98, 31
  %100 = load i32, ptr @counter, align 4
  %101 = zext i32 %100 to i64
  %102 = add i64 %99, %101
  store i64 %102, ptr %6, align 8
  %103 = load i64, ptr %6, align 8
  %104 = mul i64 %103, 31
  %105 = load i32, ptr %4, align 4
  %106 = sext i32 %105 to i64
  %107 = add i64 %104, %106
  store i64 %107, ptr %6, align 8
  %108 = load i64, ptr %6, align 8
  %109 = mul i64 %108, 31
  %110 = load ptr, ptr %5, align 8
  %111 = getelementptr inbounds ptr, ptr %110, i64 0
  %112 = load ptr, ptr %111, align 8
  %113 = getelementptr inbounds i8, ptr %112, i64 0
  %114 = load i8, ptr %113, align 1
  %115 = sext i8 %114 to i32
  %116 = icmp ne i32 %115, 0
  %117 = zext i1 %116 to i32
  %118 = sext i32 %117 to i64
  %119 = add i64 %109, %118
  store i64 %119, ptr %6, align 8
  call void @llvm.memcpy.p0.p0.i64(ptr align 16 @boxes, ptr align 8 getelementptr inbounds ([2 x %struct.box], ptr @boxes, i64 0, i64 1), i64 40, i1 false)
  %120 = load i64, ptr %6, align 8
  %121 = mul i64 %120, 31
  %122 = load i32, ptr getelementptr inbounds nuw (%struct.box, ptr @boxes, i32 0, i32 2), align 16
  %123 = sext i32 %122 to i64
  %124 = add i64 %121, %123
  store i64 %124, ptr %6, align 8
  %125 = load i64, ptr %6, align 8
  %126 = load i64, ptr %6, align 8
  %127 = lshr i64 %126, 17
  %128 = xor i64 %125, %127
  %129 = load i64, ptr %6, align 8
  %130 = lshr i64 %129, 41
  %131 = xor i64 %128, %130
  %132 = urem i64 %131, 251
  %133 = trunc i64 %132 to i32
  ret i32 %133
}

; Function Attrs: noinline nounwind optnone uwtable
define internal void @area(ptr noundef %0) #0 {
  %2 = alloca ptr, align 8
  store ptr %0, ptr %2, align 8
  %3 = load ptr, ptr %2, align 8
  %4 = getelementptr inbounds nuw %struct.box, ptr %3, i32 0, i32 2
  %5 = getelementptr inbounds nuw %struct.point, ptr %4, i32 0, i32 0
  %6 = load i32, ptr %5, align 8
  %7 = load ptr, ptr %2, align 8
  %8 = getelementptr inbounds nuw %struct.box, ptr %7, i32 0, i32 1
  %9 = getelementptr inbounds nuw %struct.point, ptr %8, i32 0, i32 0
  %10 = load i32, ptr %9, align 8
  %11 = sub nsw i32 %6, %10
  %12 = sext i32 %11 to i64
  %13 = load ptr, ptr %2, align 8
  %14 = getelementptr inbounds nuw %struct.box, ptr %13, i32 0, i32 2
  %15 = getelementptr inbounds nuw %struct.point, ptr %14, i32 0, i32 1
  %16 = load i32, ptr %15, align 4
  %17 = load ptr, ptr %2, align 8
  %18 = getelementptr inbounds nuw %struct.box, ptr %17, i32 0, i32 1
  %19 = getelementptr inbounds nuw %struct.point, ptr %18, i32 0, i32 1
  %20 = load i32, ptr %19, align 4
  %21 = sub nsw i32 %16, %20
  %22 = sext i32 %21 to i64
  %23 = mul nsw i64 %12, %22
  %24 = load ptr, ptr %2, align 8
  %25 = getelementptr inbounds nuw %struct.box, ptr %24, i32 0, i32 3
  store i64 %23, ptr %25, align 8
  %26 = load i32, ptr @counter, align 4
  %27 = add i32 %26, 3
  store i32 %27, ptr @counter, align 4
  ret void
}

; Function Attrs: noinline nounwind optnone uwtable
define internal i32 @classify(i32 noundef %0) #0 {
  %2 = alloca i32, align 4
  %3 = alloca i32, align 4
  %4 = alloca i32, align 4
  %5 = alloca i32, align 4
  store i32 %0, ptr %3, align 4
  store i32 0, ptr %4, align 4
  %6 = load i32, ptr %3, align 4
  switch i32 %6, label %20 [
    i32 0, label %7
    i32 5, label %8
    i32 6, label %11
    i32 100, label %14
    i32 101, label %14
    i32 -3, label %15
  ]

7:                                                ; preds = %1
  store i32 1, ptr %4, align 4
  br label %21

8:                                                ; preds = %1
  %9 = load i32, ptr %4, align 4
  %10 = add nsw i32 %9, 2
  store i32 %10, ptr %4, align 4
  br label %11

11:                                               ; preds = %1, %8
  %12 = load i32, ptr %4, align 4
  %13 = add nsw i32 %12, 3
  store i32 %13, ptr %4, align 4
  br label %21

14:                                               ; preds = %1, %1
  store i32 77, ptr %2, align 4
  br label %23

15:                                               ; preds = %1
  %16 = load i32, ptr %3, align 4
  %17 = load i32, ptr %3, align 4
  %18 = mul nsw i32 %16, %17
  store i32 %18, ptr %5, align 4
  %19 = load i32, ptr %5, align 4
  store i32 %19, ptr %4, align 4
  br label %21

20:                                               ; preds = %1
  store i32 -1, ptr %4, align 4
  br label %21

21:                                               ; preds = %20, %15, %11, %7
  %22 = load i32, ptr %4, align 4
  store i32 %22, ptr %2, align 4
  br label %23

23:                                               ; preds = %21, %14
  %24 = load i32, ptr %2, align 4
  ret i32 %24
}

; Function Attrs: noinline nounwind optnone uwtable
define internal i32 @loops(i32 noundef %0) #0 {
  %2 = alloca i32, align 4
  %3 = alloca i32, align 4
  %4 = alloca i32, align 4
  %5 = alloca i32, align 4
  %6 = alloca i32, align 4
  store i32 %0, ptr %2, align 4
  store i32 0, ptr %3, align 4
  store i32 0, ptr %4, align 4
  br label %7

7:                                                ; preds = %22, %17, %1
  %8 = load i32, ptr %4, align 4
  %9 = load i32, ptr %2, align 4
  %10 = icmp slt i32 %8, %9
  br i1 %10, label %11, label %26

11:                                               ; preds = %7
  %12 = load i32, ptr %4, align 4
  %13 = add nsw i32 %12, 1
  store i32 %13, ptr %4, align 4
  %14 = load i32, ptr %4, align 4
  %15 = srem i32 %14, 3
  %16 = icmp eq i32 %15, 0
  br i1 %16, label %17, label %18

17:                                               ; preds = %11
  br label %7, !llvm.loop !8

18:                                               ; preds = %11
  %19 = load i32, ptr %4, align 4
  %20 = icmp sgt i32 %19, 17
  br i1 %20, label %21, label %22

21:                                               ; preds = %18
  br label %26

22:                                               ; preds = %18
  %23 = load i32, ptr %4, align 4
  %24 = load i32, ptr %3, align 4
  %25 = add nsw i32 %24, %23
  store i32 %25, ptr %3, align 4
  br label %7, !llvm.loop !8

26:                                               ; preds = %21, %7
  br label %27

27:                                               ; preds = %38, %26
  %28 = load i32, ptr %4, align 4
  %29 = add nsw i32 %28, -1
  store i32 %29, ptr %4, align 4
  %30 = load i32, ptr %3, align 4
  %31 = xor i32 %30, %28
  store i32 %31, ptr %3, align 4
  br label %32

32:                                               ; preds = %27
  %33 = load i32, ptr %4, align 4
  %34 = icmp sgt i32 %33, 5
  br i1 %34, label %35, label %38

35:                                               ; preds = %32
  %36 = load i32, ptr %3, align 4
  %37 = icmp ne i32 %36, 0
  br label %38

38:                                               ; preds = %35, %32
  %39 = phi i1 [ false, %32 ], [ %37, %35 ]
  br i1 %39, label %27, label %40, !llvm.loop !9

40:                                               ; preds = %38
  store i32 0, ptr %5, align 4
  store i32 10, ptr %6, align 4
  br label %41

41:                                               ; preds = %53, %40
  %42 = load i32, ptr %5, align 4
  %43 = load i32, ptr %6, align 4
  %44 = icmp slt i32 %42, %43
  br i1 %44, label %45, label %58

45:                                               ; preds = %41
  br label %46

46:                                               ; preds = %45
  %47 = load i32, ptr %5, align 4
  %48 = load i32, ptr %6, align 4
  %49 = mul nsw i32 %47, %48
  %50 = load i32, ptr %3, align 4
  %51 = add nsw i32 %50, %49
  store i32 %51, ptr %3, align 4
  br label %52

52:                                               ; preds = %46
  br label %53

53:                                               ; preds = %52
  %54 = load i32, ptr %5, align 4
  %55 = add nsw i32 %54, 1
  store i32 %55, ptr %5, align 4
  %56 = load i32, ptr %6, align 4
  %57 = add nsw i32 %56, -1
  store i32 %57, ptr %6, align 4
  br label %41, !llvm.loop !10

58:                                               ; preds = %41
  store i32 0, ptr %4, align 4
  br label %59

59:                                               ; preds = %67, %58
  %60 = load i32, ptr %4, align 4
  %61 = icmp sge i32 %60, 4
  br i1 %61, label %62, label %66

62:                                               ; preds = %59
  %63 = load i32, ptr %3, align 4
  %64 = load i32, ptr %4, align 4
  %65 = add nsw i32 %63, %64
  ret i32 %65

66:                                               ; preds = %59
  br label %67

67:                                               ; preds = %66
  %68 = load i32, ptr %4, align 4
  %69 = add nsw i32 %68, 1
  store i32 %69, ptr %4, align 4
  br label %59
}

; Function Attrs: noinline nounwind optnone uwtable
define internal i32 @sides(i32 noundef %0) #0 {
  %2 = alloca i32, align 4
  %3 = alloca i32, align 4
  store i32 %0, ptr %2, align 4
  store i32 0, ptr %3, align 4
  %4 = load i32, ptr %2, align 4
  %5 = icmp sgt i32 %4, 0
  br i1 %5, label %6, label %13

6:                                                ; preds = %1
  %7 = load i32, ptr %3, align 4
  %8 = add nsw i32 %7, 1
  store i32 %8, ptr %3, align 4
  %9 = icmp ne i32 %8, 0
  br i1 %9, label %10, label %13

10:                                               ; preds = %6
  %11 = load i32, ptr %3, align 4
  %12 = add nsw i32 %11, 10
  store i32 %12, ptr %3, align 4
  br label %13

13:                                               ; preds = %10, %6, %1
  %14 = load i32, ptr %2, align 4
  %15 = icmp sgt i32 %14, 5
  br i1 %15, label %20, label %16

16:                                               ; preds = %13
  %17 = load i32, ptr %3, align 4
  %18 = add nsw i32 %17, 1
  store i32 %18, ptr %3, align 4
  %19 = icmp ne i32 %17, 0
  br i1 %19, label %20, label %23

20:                                               ; preds = %16, %13
  %21 = load i32, ptr %3, align 4
  %22 = add nsw i32 %21, 100
  store i32 %22, ptr %3, align 4
  br label %23

23:                                               ; preds = %20, %16
  %24 = load i32, ptr %3, align 4
  %25 = mul nsw i32 %24, 3
  %26 = load i32, ptr %2, align 4
  %27 = icmp ne i32 %26, 0
  br i1 %27, label %28, label %33

28:                                               ; preds = %23
  %29 = load i32, ptr %2, align 4
  %30 = icmp sgt i32 %29, 2
  %31 = zext i1 %30 to i64
  %32 = select i1 %30, i32 2, i32 3
  br label %34

33:                                               ; preds = %23
  br label %34

34:                                               ; preds = %33, %28
  %35 = phi i32 [ %32, %28 ], [ 4, %33 ]
  %36 = add nsw i32 %25, %35
  ret i32 %36
}

; Function Attrs: noinline nounwind optnone uwtable
define internal i64 @pointers() #0 {
  %1 = alloca ptr, align 8
  %2 = alloca ptr, align 8
  %3 = alloca i64, align 8
  %4 = alloca ptr, align 8
  %5 = alloca ptr, align 8
  %6 = alloca i32, align 4
  %7 = alloca [4 x i8], align 1
  %8 = alloca [6 x i32], align 16
  %9 = alloca %struct.point, align 4
  %10 = alloca %struct.point, align 4
  store ptr @grid, ptr %1, align 8
  %11 = load ptr, ptr %1, align 8
  %12 = getelementptr inbounds i32, ptr %11, i64 11
  store ptr %12, ptr %2, align 8
  %13 = load ptr, ptr %2, align 8
  %14 = load ptr, ptr %1, align 8
  %15 = ptrtoint ptr %13 to i64
  %16 = ptrtoint ptr %14 to i64
  %17 = sub i64 %15, %16
  %18 = sdiv exact i64 %17, 4
  store i64 %18, ptr %3, align 8
  %19 = load ptr, ptr %1, align 8
  %20 = getelementptr inbounds i32, ptr %19, i64 5
  store ptr %20, ptr %1, align 8
  %21 = load ptr, ptr %1, align 8
  %22 = getelementptr inbounds i32, ptr %21, i32 -1
  store ptr %22, ptr %1, align 8
  store ptr getelementptr inbounds ([4 x i32], ptr @grid, i64 1), ptr %4, align 8
  store ptr @text, ptr %5, align 8
  store i32 0, ptr %6, align 4
  br label %23

23:                                               ; preds = %28, %0
  %24 = load ptr, ptr %5, align 8
  %25 = getelementptr inbounds nuw i8, ptr %24, i32 1
  store ptr %25, ptr %5, align 8
  %26 = load i8, ptr %24, align 1
  %27 = icmp ne i8 %26, 0
  br i1 %27, label %28, label %31

28:                                               ; preds = %23
  %29 = load i32, ptr %6, align 4
  %30 = add nsw i32 %29, 1
  store i32 %30, ptr %6, align 4
  br label %23, !llvm.loop !11

31:                                               ; preds = %23
  call void @llvm.memcpy.p0.p0.i64(ptr align 1 %7, ptr align 1 @__const.pointers.local, i64 4, i1 false)
  %32 = getelementptr inbounds [4 x i8], ptr %7, i64 0, i64 1
  %33 = load i8, ptr %32, align 1
  %34 = add i8 %33, 1
  store i8 %34, ptr %32, align 1
  call void @llvm.memcpy.p0.p0.i64(ptr align 16 %8, ptr align 16 @__const.pointers.arr, i64 24, i1 false)
  %35 = getelementptr inbounds [6 x i32], ptr %8, i64 0, i64 0
  %36 = load i32, ptr %35, align 16
  %37 = getelementptr inbounds [6 x i32], ptr %8, i64 0, i64 0
  %38 = getelementptr inbounds i32, ptr %37, i64 -1
  %39 = getelementptr inbounds i32, ptr %38, i64 0
  %40 = getelementptr inbounds i32, ptr %39, i64 0
  %41 = icmp ne ptr %40, null
  br i1 %41, label %42, label %44

42:                                               ; preds = %31
  %43 = getelementptr inbounds [6 x i32], ptr %8, i64 0, i64 0
  br label %46

44:                                               ; preds = %31
  %45 = getelementptr inbounds [6 x i32], ptr %8, i64 0, i64 0
  br label %46

46:                                               ; preds = %44, %42
  %47 = phi ptr [ %43, %42 ], [ %45, %44 ]
  %48 = getelementptr inbounds i32, ptr %47, i64 2
  %49 = load i32, ptr %48, align 4
  %50 = add nsw i32 %36, %49
  %51 = getelementptr inbounds [6 x i32], ptr %8, i64 0, i64 5
  store i32 %50, ptr %51, align 4
  call void @llvm.memcpy.p0.p0.i64(ptr align 4 %9, ptr align 4 @__const.pointers.a, i64 8, i1 false)
  call void @llvm.memcpy.p0.p0.i64(ptr align 4 %10, ptr align 4 %9, i64 8, i1 false)
  %52 = getelementptr inbounds nuw %struct.point, ptr %10, i32 0, i32 0
  %53 = load i32, ptr %52, align 4
  %54 = add nsw i32 %53, 40
  store i32 %54, ptr %52, align 4
  call void @llvm.memcpy.p0.p0.i64(ptr align 4 %9, ptr align 4 %10, i64 8, i1 false)
  %55 = load i64, ptr %3, align 8
  %56 = load ptr, ptr %1, align 8
  %57 = load i32, ptr %56, align 4
  %58 = sext i32 %57 to i64
  %59 = add nsw i64 %55, %58
  %60 = load ptr, ptr %4, align 8
  %61 = getelementptr inbounds [4 x i32], ptr %60, i64 0, i64 1
  %62 = load i32, ptr %61, align 4
  %63 = sext i32 %62 to i64
  %64 = add nsw i64 %59, %63
  %65 = load ptr, ptr %4, align 8
  %66 = getelementptr inbounds [4 x i32], ptr %65, i64 1
  %67 = getelementptr inbounds [4 x i32], ptr %66, i64 0, i64 0
  %68 = load i32, ptr %67, align 4
  %69 = sext i32 %68 to i64
  %70 = add nsw i64 %64, %69
  %71 = load i32, ptr %6, align 4
  %72 = sext i32 %71 to i64
  %73 = add nsw i64 %70, %72
  %74 = add i64 %73, 18
  %75 = getelementptr inbounds [4 x i8], ptr %7, i64 0, i64 1
  %76 = load i8, ptr %75, align 1
  %77 = sext i8 %76 to i64
  %78 = add i64 %74, %77
  %79 = getelementptr inbounds [6 x i32], ptr %8, i64 0, i64 5
  %80 = load i32, ptr %79, align 4
  %81 = sext i32 %80 to i64
  %82 = add i64 %78, %81
  %83 = getelementptr inbounds nuw %struct.point, ptr %9, i32 0, i32 0
  %84 = load i32, ptr %83, align 4
  %85 = sext i32 %84 to i64
  %86 = add i64 %82, %85
  %87 = getelementptr inbounds nuw %struct.point, ptr %9, i32 0, i32 1
  %88 = load i32, ptr %87, align 4
  %89 = sext i32 %88 to i64
  %90 = add i64 %86, %89
  %91 = add i64 %90, 40
  %92 = load ptr, ptr %1, align 8
  %93 = load ptr, ptr %2, align 8
  %94 = icmp ult ptr %92, %93
  %95 = zext i1 %94 to i32
  %96 = mul nsw i32 %95, 1000
  %97 = sext i32 %96 to i64
  %98 = add i64 %91, %97
  %99 = load ptr, ptr %2, align 8
  %100 = icmp ne ptr %99, null
  %101 = zext i1 %100 to i32
  %102 = sext i32 %101 to i64
  %103 = add i64 %98, %102
  ret i64 %103
}

; Function Attrs: noinline nounwind optnone uwtable
define internal i64 @numbers(i32 noundef %0, i32 noundef %1) #0 {
  %3 = alloca i32, align 4
  %4 = alloca i32, align 4
  %5 = alloca i8, align 1
  %6 = alloca i16, align 2
  %7 = alloca i16, align 2
  %8 = alloca i8, align 1
  %9 = alloca i64, align 8
  %10 = alloca i64, align 8
  %11 = alloca i8, align 1
  %12 = alloca double, align 8
  %13 = alloca float, align 4
  %14 = alloca i32, align 4
  %15 = alloca i32, align 4
  store i32 %0, ptr %3, align 4
  store i32 %1, ptr %4, align 4
  %16 = load i32, ptr %3, align 4
  %17 = mul nsw i32 %16, 3
  %18 = trunc i32 %17 to i8
  store i8 %18, ptr %5, align 1
  %19 = load i32, ptr %3, align 4
  %20 = shl i32 %19, 9
  %21 = trunc i32 %20 to i16
  store i16 %21, ptr %6, align 2
  %22 = load i32, ptr %3, align 4
  %23 = trunc i32 %22 to i16
  store i16 %23, ptr %7, align 2
  %24 = load i32, ptr %4, align 4
  %25 = trunc i32 %24 to i8
  store i8 %25, ptr %8, align 1
  %26 = load i32, ptr %3, align 4
  %27 = sext i32 %26 to i64
  %28 = load i32, ptr %4, align 4
  %29 = zext i32 %28 to i64
  %30 = mul nsw i64 %27, %29
  store i64 %30, ptr %9, align 8
  %31 = load i32, ptr %3, align 4
  %32 = zext i32 %31 to i64
  store i64 %32, ptr %10, align 8
  %33 = load i32, ptr %3, align 4
  %34 = sdiv i32 %33, 3
  store i32 %34, ptr %3, align 4
  %35 = load i32, ptr %3, align 4
  %36 = srem i32 %35, 100
  store i32 %36, ptr %3, align 4
  %37 = load i32, ptr %4, align 4
  %38 = lshr i32 %37, 3
  store i32 %38, ptr %4, align 4
  %39 = load i32, ptr %4, align 4
  %40 = udiv i32 %39, 7
  store i32 %40, ptr %4, align 4
  %41 = load i32, ptr %3, align 4
  %42 = sext i32 %41 to i64
  %43 = load i64, ptr %9, align 8
  %44 = sub nsw i64 %43, %42
  store i64 %44, ptr %9, align 8
  %45 = load i64, ptr %9, align 8
  %46 = mul nsw i64 %45, -3
  store i64 %46, ptr %9, align 8
  %47 = load i64, ptr %9, align 8
  %48 = ashr i64 %47, 2
  store i64 %48, ptr %9, align 8
  %49 = load i32, ptr %4, align 4
  %50 = icmp ne i32 %49, 0
  %51 = zext i1 %50 to i8
  store i8 %51, ptr %11, align 1
  %52 = load i8, ptr %11, align 1
  %53 = trunc i8 %52 to i1
  %54 = xor i1 %53, true
  %55 = zext i1 %54 to i8
  store i8 %55, ptr %11, align 1
  %56 = load i32, ptr %4, align 4
  %57 = uitofp i32 %56 to double
  %58 = fdiv double %57, 3.000000e+00
  %59 = load i32, ptr %3, align 4
  %60 = sitofp i32 %59 to double
  %61 = fadd double %58, %60
  store double %61, ptr %12, align 8
  %62 = load double, ptr %12, align 8
  %63 = fptrunc double %62 to float
  %64 = fmul float %63, 1.500000e+00
  store float %64, ptr %13, align 4
  %65 = load float, ptr %13, align 4
  %66 = fadd float %65, 2.000000e+00
  store float %66, ptr %13, align 4
  %67 = load float, ptr %13, align 4
  %68 = fpext float %67 to double
  %69 = load double, ptr %12, align 8
  %70 = fsub double %69, %68
  store double %70, ptr %12, align 8
  %71 = load double, ptr %12, align 8
  %72 = fdiv double %71, 7.000000e+00
  store double %72, ptr %12, align 8
  %73 = load double, ptr %12, align 8
  %74 = fmul double %73, 1.000000e+03
  %75 = fptosi double %74 to i32
  store i32 %75, ptr %14, align 4
  %76 = load float, ptr %13, align 4
  %77 = fcmp olt float %76, 0.000000e+00
  br i1 %77, label %78, label %81

78:                                               ; preds = %2
  %79 = load float, ptr %13, align 4
  %80 = fneg float %79
  br label %83

81:                                               ; preds = %2
  %82 = load float, ptr %13, align 4
  br label %83

83:                                               ; preds = %81, %78
  %84 = phi float [ %80, %78 ], [ %82, %81 ]
  %85 = fptoui float %84 to i32
  store i32 %85, ptr %15, align 4
  %86 = load i8, ptr %5, align 1
  %87 = add i8 %86, 1
  store i8 %87, ptr %5, align 1
  %88 = load i16, ptr %6, align 2
  %89 = add i16 %88, -1
  store i16 %89, ptr %6, align 2
  %90 = load i8, ptr %8, align 1
  %91 = zext i8 %90 to i32
  %92 = add nsw i32 %91, 200
  %93 = trunc i32 %92 to i8
  store i8 %93, ptr %8, align 1
  %94 = load i16, ptr %7, align 2
  %95 = zext i16 %94 to i32
  %96 = shl i32 %95, 3
  %97 = trunc i32 %96 to i16
  store i16 %97, ptr %7, align 2
  %98 = load i8, ptr %5, align 1
  %99 = sext i8 %98 to i64
  %100 = load i16, ptr %6, align 2
  %101 = sext i16 %100 to i64
  %102 = mul i64 %101, 3
  %103 = add i64 %99, %102
  %104 = load i16, ptr %7, align 2
  %105 = zext i16 %104 to i64
  %106 = mul i64 %105, 5
  %107 = add i64 %103, %106
  %108 = load i8, ptr %8, align 1
  %109 = zext i8 %108 to i64
  %110 = mul i64 %109, 7
  %111 = add i64 %107, %110
  %112 = load i64, ptr %9, align 8
  %113 = mul i64 %112, 11
  %114 = add i64 %111, %113
  %115 = load i64, ptr %10, align 8
  %116 = add i64 %114, %115
  %117 = load i32, ptr %3, align 4
  %118 = sext i32 %117 to i64
  %119 = add i64 %116, %118
  %120 = load i32, ptr %4, align 4
  %121 = zext i32 %120 to i64
  %122 = add i64 %119, %121
  %123 = load i8, ptr %11, align 1
  %124 = trunc i8 %123 to i1
  %125 = zext i1 %124 to i64
  %126 = add i64 %122, %125
  %127 = load i32, ptr %14, align 4
  %128 = sext i32 %127 to i64
  %129 = mul i64 %128, 13
  %130 = add i64 %126, %129
  %131 = load i32, ptr %15, align 4
  %132 = zext i32 %131 to i64
  %133 = add i64 %130, %132
  %134 = add i64 %133, 255
  %135 = add i64 %134, -3
  %136 = add i64 %135, -1
  %137 = load i32, ptr %4, align 4
  %138 = xor i32 %137, -1
  %139 = zext i32 %138 to i64
  %140 = add i64 %136, %139
  %141 = load i32, ptr %3, align 4
  %142 = icmp sgt i32 %141, -1
  %143 = zext i1 %142 to i32
  %144 = sext i32 %143 to i64
  %145 = add i64 %140, %144
  %146 = load i32, ptr %4, align 4
  %147 = icmp ugt i32 %146, 1
  %148 = zext i1 %147 to i32
  %149 = sext i32 %148 to i64
  %150 = add i64 %145, %149
  %151 = add i64 %150, 0
  ret i64 %151
}

; Function Attrs: noinline nounwind optnone uwtable
define internal i32 @next() #0 {
  %1 = load i32, ptr @next.n, align 4
  %2 = add nsw i32 %1, 1
  store i32 %2, ptr @next.n, align 4
  ret i32 %2
}

; Function Attrs: nocallback nofree nounwind willreturn memory(argmem: readwrite)
declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1

attributes #0 = { noinline nounwind optnone uwtable "frame-pointer"="all" "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { nocallback nofree nounwind willreturn memory(argmem: readwrite) }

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
!11 = distinct !{!11, !7}
