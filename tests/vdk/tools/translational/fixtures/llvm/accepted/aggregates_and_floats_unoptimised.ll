; ModuleID = 'aggregates_and_floats.c'
source_filename = "aggregates_and_floats.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

%struct.node = type { i8, i32, [3 x i16], double, float }

@bytes = dso_local global <{ i8, i8, i8, i8, i8, [11 x i8] }> <{ i8 -1, i8 1, i8 2, i8 -128, i8 4, [11 x i8] zeroinitializer }>, align 16
@big = internal global i64 -1234567890123, align 8
@nodes = internal global [3 x { i8, [3 x i8], i32, [3 x i16], [2 x i8], double, float, [4 x i8] }] [{ i8, [3 x i8], i32, [3 x i16], [2 x i8], double, float, [4 x i8] } { i8 1, [3 x i8] zeroinitializer, i32 100, [3 x i16] [i16 1, i16 2, i16 3], [2 x i8] zeroinitializer, double 1.500000e+00, float 2.500000e-01, [4 x i8] zeroinitializer }, { i8, [3 x i8], i32, [3 x i16], [2 x i8], double, float, [4 x i8] } { i8 -2, [3 x i8] zeroinitializer, i32 -200, [3 x i16] [i16 -1, i16 5, i16 6], [2 x i8] zeroinitializer, double -2.250000e+00, float 3.000000e+00, [4 x i8] zeroinitializer }, { i8, [3 x i8], i32, [3 x i16], [2 x i8], double, float, [4 x i8] } { i8 3, [3 x i8] zeroinitializer, i32 300, [3 x i16] [i16 7, i16 8, i16 9], [2 x i8] zeroinitializer, double 1.000000e+10, float 0xBFB99999A0000000, [4 x i8] zeroinitializer }], align 16

; Function Attrs: noinline nounwind optnone uwtable
define dso_local i32 @walk(ptr noundef %0, i32 noundef %1) #0 {
  %3 = alloca ptr, align 8
  %4 = alloca i32, align 4
  %5 = alloca i32, align 4
  %6 = alloca i32, align 4
  store ptr %0, ptr %3, align 8
  store i32 %1, ptr %4, align 4
  store i32 0, ptr %5, align 4
  store i32 0, ptr %6, align 4
  br label %7

7:                                                ; preds = %60, %2
  %8 = load i32, ptr %6, align 4
  %9 = load i32, ptr %4, align 4
  %10 = icmp slt i32 %8, %9
  br i1 %10, label %11, label %63

11:                                               ; preds = %7
  %12 = load ptr, ptr %3, align 8
  %13 = load i32, ptr %6, align 4
  %14 = sext i32 %13 to i64
  %15 = getelementptr inbounds %struct.node, ptr %12, i64 %14
  %16 = getelementptr inbounds nuw %struct.node, ptr %15, i32 0, i32 0
  %17 = load i8, ptr %16, align 8
  %18 = sext i8 %17 to i32
  %19 = load ptr, ptr %3, align 8
  %20 = load i32, ptr %6, align 4
  %21 = sext i32 %20 to i64
  %22 = getelementptr inbounds %struct.node, ptr %19, i64 %21
  %23 = getelementptr inbounds nuw %struct.node, ptr %22, i32 0, i32 1
  %24 = load i32, ptr %23, align 4
  %25 = add nsw i32 %18, %24
  %26 = load ptr, ptr %3, align 8
  %27 = load i32, ptr %6, align 4
  %28 = sext i32 %27 to i64
  %29 = getelementptr inbounds %struct.node, ptr %26, i64 %28
  %30 = getelementptr inbounds nuw %struct.node, ptr %29, i32 0, i32 2
  %31 = load i32, ptr %6, align 4
  %32 = srem i32 %31, 3
  %33 = sext i32 %32 to i64
  %34 = getelementptr inbounds [3 x i16], ptr %30, i64 0, i64 %33
  %35 = load i16, ptr %34, align 2
  %36 = zext i16 %35 to i32
  %37 = add nsw i32 %25, %36
  %38 = load ptr, ptr %3, align 8
  %39 = load i32, ptr %6, align 4
  %40 = sext i32 %39 to i64
  %41 = getelementptr inbounds %struct.node, ptr %38, i64 %40
  %42 = getelementptr inbounds nuw %struct.node, ptr %41, i32 0, i32 4
  %43 = load float, ptr %42, align 8
  %44 = fmul float %43, 8.000000e+00
  %45 = fptosi float %44 to i32
  %46 = add nsw i32 %37, %45
  %47 = load i32, ptr %5, align 4
  %48 = add nsw i32 %47, %46
  store i32 %48, ptr %5, align 4
  %49 = load ptr, ptr %3, align 8
  %50 = load i32, ptr %6, align 4
  %51 = sext i32 %50 to i64
  %52 = getelementptr inbounds %struct.node, ptr %49, i64 %51
  %53 = getelementptr inbounds nuw %struct.node, ptr %52, i32 0, i32 3
  %54 = load double, ptr %53, align 8
  %55 = fcmp ogt double %54, 0.000000e+00
  br i1 %55, label %56, label %59

56:                                               ; preds = %11
  %57 = load i32, ptr %5, align 4
  %58 = xor i32 %57, 5
  store i32 %58, ptr %5, align 4
  br label %59

59:                                               ; preds = %56, %11
  br label %60

60:                                               ; preds = %59
  %61 = load i32, ptr %6, align 4
  %62 = add nsw i32 %61, 1
  store i32 %62, ptr %6, align 4
  br label %7, !llvm.loop !6

63:                                               ; preds = %7
  %64 = load i32, ptr %5, align 4
  ret i32 %64
}

; Function Attrs: noinline nounwind optnone uwtable
define dso_local i32 @swaps(i32 noundef %0) #0 {
  %2 = alloca i32, align 4
  %3 = alloca i32, align 4
  %4 = alloca i32, align 4
  %5 = alloca i32, align 4
  %6 = alloca i32, align 4
  %7 = alloca i32, align 4
  store i32 %0, ptr %2, align 4
  store i32 1, ptr %3, align 4
  store i32 2, ptr %4, align 4
  store i32 3, ptr %5, align 4
  store i32 0, ptr %6, align 4
  br label %8

8:                                                ; preds = %19, %1
  %9 = load i32, ptr %6, align 4
  %10 = load i32, ptr %2, align 4
  %11 = icmp slt i32 %9, %10
  br i1 %11, label %12, label %22

12:                                               ; preds = %8
  %13 = load i32, ptr %3, align 4
  store i32 %13, ptr %7, align 4
  %14 = load i32, ptr %4, align 4
  store i32 %14, ptr %3, align 4
  %15 = load i32, ptr %5, align 4
  store i32 %15, ptr %4, align 4
  %16 = load i32, ptr %7, align 4
  %17 = load i32, ptr %6, align 4
  %18 = add nsw i32 %16, %17
  store i32 %18, ptr %5, align 4
  br label %19

19:                                               ; preds = %12
  %20 = load i32, ptr %6, align 4
  %21 = add nsw i32 %20, 1
  store i32 %21, ptr %6, align 4
  br label %8, !llvm.loop !8

22:                                               ; preds = %8
  %23 = load i32, ptr %3, align 4
  %24 = mul nsw i32 %23, 100
  %25 = load i32, ptr %4, align 4
  %26 = mul nsw i32 %25, 10
  %27 = add nsw i32 %24, %26
  %28 = load i32, ptr %5, align 4
  %29 = add nsw i32 %27, %28
  ret i32 %29
}

; Function Attrs: noinline nounwind optnone uwtable
define dso_local i32 @fc(double noundef %0, double noundef %1) #0 {
  %3 = alloca double, align 8
  %4 = alloca double, align 8
  store double %0, ptr %3, align 8
  store double %1, ptr %4, align 8
  %5 = load double, ptr %3, align 8
  %6 = load double, ptr %4, align 8
  %7 = fcmp olt double %5, %6
  %8 = zext i1 %7 to i32
  %9 = load double, ptr %3, align 8
  %10 = load double, ptr %4, align 8
  %11 = fcmp ole double %9, %10
  %12 = zext i1 %11 to i32
  %13 = shl i32 %12, 1
  %14 = or i32 %8, %13
  %15 = load double, ptr %3, align 8
  %16 = load double, ptr %4, align 8
  %17 = fcmp ogt double %15, %16
  %18 = zext i1 %17 to i32
  %19 = shl i32 %18, 2
  %20 = or i32 %14, %19
  %21 = load double, ptr %3, align 8
  %22 = load double, ptr %4, align 8
  %23 = fcmp oge double %21, %22
  %24 = zext i1 %23 to i32
  %25 = shl i32 %24, 3
  %26 = or i32 %20, %25
  %27 = load double, ptr %3, align 8
  %28 = load double, ptr %4, align 8
  %29 = fcmp oeq double %27, %28
  %30 = zext i1 %29 to i32
  %31 = shl i32 %30, 4
  %32 = or i32 %26, %31
  %33 = load double, ptr %3, align 8
  %34 = load double, ptr %4, align 8
  %35 = fcmp une double %33, %34
  %36 = zext i1 %35 to i32
  %37 = shl i32 %36, 5
  %38 = or i32 %32, %37
  %39 = load double, ptr %3, align 8
  %40 = load double, ptr %4, align 8
  %41 = fcmp uno double %39, %40
  %42 = zext i1 %41 to i32
  %43 = shl i32 %42, 6
  %44 = or i32 %38, %43
  %45 = load double, ptr %3, align 8
  %46 = load double, ptr %4, align 8
  %47 = fcmp one double %45, %46
  %48 = zext i1 %47 to i32
  %49 = shl i32 %48, 7
  %50 = or i32 %44, %49
  %51 = load double, ptr %3, align 8
  %52 = load double, ptr %4, align 8
  %53 = fcmp olt double %51, %52
  %54 = xor i1 %53, true
  %55 = zext i1 %54 to i32
  %56 = shl i32 %55, 8
  %57 = or i32 %50, %56
  ret i32 %57
}

; Function Attrs: noinline nounwind optnone uwtable
define dso_local i64 @sh(i64 noundef %0, i32 noundef %1) #0 {
  %3 = alloca i64, align 8
  %4 = alloca i32, align 4
  store i64 %0, ptr %3, align 8
  store i32 %1, ptr %4, align 4
  %5 = load i64, ptr %3, align 8
  %6 = load i32, ptr %4, align 4
  %7 = zext i32 %6 to i64
  %8 = ashr i64 %5, %7
  %9 = load i64, ptr %3, align 8
  %10 = load i32, ptr %4, align 4
  %11 = zext i32 %10 to i64
  %12 = lshr i64 %9, %11
  %13 = add nsw i64 %8, %12
  %14 = load i64, ptr %3, align 8
  %15 = load i32, ptr %4, align 4
  %16 = and i32 %15, 7
  %17 = zext i32 %16 to i64
  %18 = shl i64 %14, %17
  %19 = add nsw i64 %13, %18
  %20 = load i64, ptr %3, align 8
  %21 = sdiv i64 %20, 7
  %22 = add nsw i64 %19, %21
  %23 = load i64, ptr %3, align 8
  %24 = srem i64 %23, 7
  %25 = add nsw i64 %22, %24
  %26 = load i64, ptr %3, align 8
  %27 = urem i64 %26, 11
  %28 = add nsw i64 %25, %27
  ret i64 %28
}

; Function Attrs: noinline nounwind optnone uwtable
define dso_local i32 @minmax(i32 noundef %0, i32 noundef %1, i32 noundef %2) #0 {
  %4 = alloca i32, align 4
  %5 = alloca i32, align 4
  %6 = alloca i32, align 4
  %7 = alloca i32, align 4
  %8 = alloca i32, align 4
  store i32 %0, ptr %4, align 4
  store i32 %1, ptr %5, align 4
  store i32 %2, ptr %6, align 4
  %9 = load i32, ptr %4, align 4
  %10 = load i32, ptr %5, align 4
  %11 = icmp sgt i32 %9, %10
  br i1 %11, label %12, label %14

12:                                               ; preds = %3
  %13 = load i32, ptr %4, align 4
  br label %16

14:                                               ; preds = %3
  %15 = load i32, ptr %5, align 4
  br label %16

16:                                               ; preds = %14, %12
  %17 = phi i32 [ %13, %12 ], [ %15, %14 ]
  store i32 %17, ptr %7, align 4
  %18 = load i32, ptr %6, align 4
  %19 = icmp ult i32 %18, 10
  br i1 %19, label %20, label %22

20:                                               ; preds = %16
  %21 = load i32, ptr %6, align 4
  br label %23

22:                                               ; preds = %16
  br label %23

23:                                               ; preds = %22, %20
  %24 = phi i32 [ %21, %20 ], [ 10, %22 ]
  store i32 %24, ptr %8, align 4
  %25 = load i32, ptr %7, align 4
  %26 = load i32, ptr %8, align 4
  %27 = add nsw i32 %25, %26
  %28 = load i32, ptr %4, align 4
  %29 = icmp slt i32 %28, 0
  br i1 %29, label %30, label %33

30:                                               ; preds = %23
  %31 = load i32, ptr %4, align 4
  %32 = sub nsw i32 0, %31
  br label %35

33:                                               ; preds = %23
  %34 = load i32, ptr %4, align 4
  br label %35

35:                                               ; preds = %33, %30
  %36 = phi i32 [ %32, %30 ], [ %34, %33 ]
  %37 = add nsw i32 %27, %36
  ret i32 %37
}

; Function Attrs: noinline nounwind optnone uwtable
define dso_local i32 @mem(i32 noundef %0) #0 {
  %2 = alloca i32, align 4
  %3 = alloca [64 x i8], align 16
  %4 = alloca [8 x i32], align 16
  %5 = alloca i32, align 4
  %6 = alloca i32, align 4
  %7 = alloca i32, align 4
  store i32 %0, ptr %2, align 4
  call void @llvm.memset.p0.i64(ptr align 16 %4, i8 0, i64 32, i1 false)
  %8 = getelementptr inbounds [64 x i8], ptr %3, i64 0, i64 0
  call void @llvm.memset.p0.i64(ptr align 16 %8, i8 7, i64 32, i1 false)
  %9 = getelementptr inbounds [64 x i8], ptr %3, i64 0, i64 0
  %10 = getelementptr inbounds i8, ptr %9, i64 32
  call void @llvm.memcpy.p0.p0.i64(ptr align 1 %10, ptr align 16 @bytes, i64 16, i1 false)
  %11 = load i32, ptr %2, align 4
  %12 = load i32, ptr %2, align 4
  %13 = and i32 %12, 7
  %14 = sext i32 %13 to i64
  %15 = getelementptr inbounds [8 x i32], ptr %4, i64 0, i64 %14
  store i32 %11, ptr %15, align 4
  store i32 0, ptr %5, align 4
  store i32 0, ptr %6, align 4
  br label %16

16:                                               ; preds = %27, %1
  %17 = load i32, ptr %6, align 4
  %18 = icmp slt i32 %17, 48
  br i1 %18, label %19, label %30

19:                                               ; preds = %16
  %20 = load i32, ptr %6, align 4
  %21 = sext i32 %20 to i64
  %22 = getelementptr inbounds [64 x i8], ptr %3, i64 0, i64 %21
  %23 = load i8, ptr %22, align 1
  %24 = zext i8 %23 to i32
  %25 = load i32, ptr %5, align 4
  %26 = add nsw i32 %25, %24
  store i32 %26, ptr %5, align 4
  br label %27

27:                                               ; preds = %19
  %28 = load i32, ptr %6, align 4
  %29 = add nsw i32 %28, 1
  store i32 %29, ptr %6, align 4
  br label %16, !llvm.loop !9

30:                                               ; preds = %16
  store i32 0, ptr %7, align 4
  br label %31

31:                                               ; preds = %41, %30
  %32 = load i32, ptr %7, align 4
  %33 = icmp slt i32 %32, 8
  br i1 %33, label %34, label %44

34:                                               ; preds = %31
  %35 = load i32, ptr %7, align 4
  %36 = sext i32 %35 to i64
  %37 = getelementptr inbounds [8 x i32], ptr %4, i64 0, i64 %36
  %38 = load i32, ptr %37, align 4
  %39 = load i32, ptr %5, align 4
  %40 = add nsw i32 %39, %38
  store i32 %40, ptr %5, align 4
  br label %41

41:                                               ; preds = %34
  %42 = load i32, ptr %7, align 4
  %43 = add nsw i32 %42, 1
  store i32 %43, ptr %7, align 4
  br label %31, !llvm.loop !10

44:                                               ; preds = %31
  %45 = load i32, ptr %5, align 4
  ret i32 %45
}

; Function Attrs: nocallback nofree nounwind willreturn memory(argmem: write)
declare void @llvm.memset.p0.i64(ptr writeonly captures(none), i8, i64, i1 immarg) #1

; Function Attrs: nocallback nofree nounwind willreturn memory(argmem: readwrite)
declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #2

; Function Attrs: noinline nounwind optnone uwtable
define dso_local float @flt(i32 noundef %0, i32 noundef %1, float noundef %2) #0 {
  %4 = alloca i32, align 4
  %5 = alloca i32, align 4
  %6 = alloca float, align 4
  %7 = alloca float, align 4
  %8 = alloca double, align 8
  store i32 %0, ptr %4, align 4
  store i32 %1, ptr %5, align 4
  store float %2, ptr %6, align 4
  %9 = load i32, ptr %4, align 4
  %10 = sitofp i32 %9 to float
  %11 = load i32, ptr %5, align 4
  %12 = uitofp i32 %11 to float
  %13 = fdiv float %10, %12
  %14 = load float, ptr %6, align 4
  %15 = fadd float %13, %14
  store float %15, ptr %7, align 4
  %16 = load float, ptr %7, align 4
  %17 = fneg float %16
  store float %17, ptr %7, align 4
  %18 = load float, ptr %7, align 4
  %19 = fpext float %18 to double
  store double %19, ptr %8, align 8
  %20 = load double, ptr %8, align 8
  %21 = load float, ptr %6, align 4
  %22 = fptoui float %21 to i8
  %23 = uitofp i8 %22 to double
  %24 = call double @llvm.fmuladd.f64(double %20, double 3.000000e+00, double %23)
  %25 = fptrunc double %24 to float
  ret float %25
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare double @llvm.fmuladd.f64(double, double, double) #3

; Function Attrs: noinline nounwind optnone uwtable
define dso_local i32 @bools(i32 noundef %0, i32 noundef %1) #0 {
  %3 = alloca i32, align 4
  %4 = alloca i32, align 4
  %5 = alloca i8, align 1
  %6 = alloca i8, align 1
  %7 = alloca i8, align 1
  store i32 %0, ptr %3, align 4
  store i32 %1, ptr %4, align 4
  %8 = load i32, ptr %3, align 4
  %9 = icmp sgt i32 %8, 3
  %10 = zext i1 %9 to i8
  store i8 %10, ptr %5, align 1
  %11 = load i32, ptr %4, align 4
  %12 = icmp slt i32 %11, 2
  %13 = zext i1 %12 to i8
  store i8 %13, ptr %6, align 1
  %14 = load i8, ptr %5, align 1
  %15 = trunc i8 %14 to i1
  %16 = zext i1 %15 to i32
  %17 = load i8, ptr %6, align 1
  %18 = trunc i8 %17 to i1
  %19 = zext i1 %18 to i32
  %20 = xor i32 %16, %19
  %21 = icmp ne i32 %20, 0
  %22 = zext i1 %21 to i8
  store i8 %22, ptr %7, align 1
  %23 = load i8, ptr %5, align 1
  %24 = trunc i8 %23 to i1
  br i1 %24, label %25, label %33

25:                                               ; preds = %2
  %26 = load i8, ptr %6, align 1
  %27 = trunc i8 %26 to i1
  br i1 %27, label %33, label %28

28:                                               ; preds = %25
  %29 = load i8, ptr %7, align 1
  %30 = trunc i8 %29 to i1
  %31 = xor i1 %30, true
  %32 = zext i1 %31 to i8
  store i8 %32, ptr %7, align 1
  br label %33

33:                                               ; preds = %28, %25, %2
  %34 = load i8, ptr %7, align 1
  %35 = trunc i8 %34 to i1
  %36 = zext i1 %35 to i32
  %37 = load i8, ptr %5, align 1
  %38 = trunc i8 %37 to i1
  %39 = zext i1 %38 to i32
  %40 = load i8, ptr %6, align 1
  %41 = trunc i8 %40 to i1
  %42 = zext i1 %41 to i32
  %43 = or i32 %39, %42
  %44 = mul nsw i32 %43, 2
  %45 = add nsw i32 %36, %44
  %46 = load i8, ptr %5, align 1
  %47 = trunc i8 %46 to i1
  %48 = zext i1 %47 to i32
  %49 = mul nsw i32 %48, 4
  %50 = add nsw i32 %45, %49
  ret i32 %50
}

; Function Attrs: noinline nounwind optnone uwtable
define dso_local i32 @main(i32 noundef %0, ptr noundef %1) #0 {
  %3 = alloca i32, align 4
  %4 = alloca i32, align 4
  %5 = alloca ptr, align 8
  %6 = alloca i64, align 8
  store i32 0, ptr %3, align 4
  store i32 %0, ptr %4, align 4
  store ptr %1, ptr %5, align 8
  store i64 17, ptr %6, align 8
  %7 = load i64, ptr %6, align 8
  %8 = mul i64 %7, 31
  %9 = call i32 @walk(ptr noundef @nodes, i32 noundef 3)
  %10 = sext i32 %9 to i64
  %11 = add i64 %8, %10
  store i64 %11, ptr %6, align 8
  %12 = load i64, ptr %6, align 8
  %13 = mul i64 %12, 31
  %14 = call i32 @swaps(i32 noundef 7)
  %15 = sext i32 %14 to i64
  %16 = add i64 %13, %15
  store i64 %16, ptr %6, align 8
  %17 = load i64, ptr %6, align 8
  %18 = mul i64 %17, 31
  %19 = call i32 @swaps(i32 noundef 0)
  %20 = sext i32 %19 to i64
  %21 = add i64 %18, %20
  store i64 %21, ptr %6, align 8
  %22 = load i64, ptr %6, align 8
  %23 = mul i64 %22, 31
  %24 = call i32 @fc(double noundef 1.000000e+00, double noundef 2.000000e+00)
  %25 = sext i32 %24 to i64
  %26 = add i64 %23, %25
  store i64 %26, ptr %6, align 8
  %27 = load i64, ptr %6, align 8
  %28 = mul i64 %27, 31
  %29 = call i32 @fc(double noundef 2.000000e+00, double noundef 1.000000e+00)
  %30 = sext i32 %29 to i64
  %31 = add i64 %28, %30
  store i64 %31, ptr %6, align 8
  %32 = load i64, ptr %6, align 8
  %33 = mul i64 %32, 31
  %34 = call i32 @fc(double noundef 3.000000e+00, double noundef 3.000000e+00)
  %35 = sext i32 %34 to i64
  %36 = add i64 %33, %35
  store i64 %36, ptr %6, align 8
  %37 = load i64, ptr %6, align 8
  %38 = mul i64 %37, 31
  %39 = call i32 @fc(double noundef 0x7FF8000000000000, double noundef 1.000000e+00)
  %40 = sext i32 %39 to i64
  %41 = add i64 %38, %40
  store i64 %41, ptr %6, align 8
  %42 = load i64, ptr %6, align 8
  %43 = mul i64 %42, 31
  %44 = load i64, ptr @big, align 8
  %45 = call i64 @sh(i64 noundef %44, i32 noundef 5)
  %46 = add i64 %43, %45
  store i64 %46, ptr %6, align 8
  %47 = load i64, ptr %6, align 8
  %48 = mul i64 %47, 31
  %49 = call i64 @sh(i64 noundef 999999, i32 noundef 13)
  %50 = add i64 %48, %49
  store i64 %50, ptr %6, align 8
  %51 = load i64, ptr %6, align 8
  %52 = mul i64 %51, 31
  %53 = call i32 @minmax(i32 noundef -7, i32 noundef 3, i32 noundef 100)
  %54 = sext i32 %53 to i64
  %55 = add i64 %52, %54
  store i64 %55, ptr %6, align 8
  %56 = load i64, ptr %6, align 8
  %57 = mul i64 %56, 31
  %58 = call i32 @minmax(i32 noundef 9, i32 noundef -3, i32 noundef 2)
  %59 = sext i32 %58 to i64
  %60 = add i64 %57, %59
  store i64 %60, ptr %6, align 8
  %61 = load i64, ptr %6, align 8
  %62 = mul i64 %61, 31
  %63 = call i32 @mem(i32 noundef 13)
  %64 = sext i32 %63 to i64
  %65 = add i64 %62, %64
  store i64 %65, ptr %6, align 8
  %66 = load i64, ptr %6, align 8
  %67 = mul i64 %66, 31
  %68 = call float @flt(i32 noundef 7, i32 noundef 3, float noundef 2.500000e+00)
  %69 = fmul float %68, 1.000000e+03
  %70 = fptosi float %69 to i32
  %71 = sext i32 %70 to i64
  %72 = add i64 %67, %71
  store i64 %72, ptr %6, align 8
  %73 = load i64, ptr %6, align 8
  %74 = mul i64 %73, 31
  %75 = call i32 @bools(i32 noundef 5, i32 noundef 0)
  %76 = sext i32 %75 to i64
  %77 = add i64 %74, %76
  store i64 %77, ptr %6, align 8
  %78 = load i64, ptr %6, align 8
  %79 = mul i64 %78, 31
  %80 = call i32 @bools(i32 noundef 1, i32 noundef 9)
  %81 = sext i32 %80 to i64
  %82 = add i64 %79, %81
  store i64 %82, ptr %6, align 8
  %83 = load i64, ptr %6, align 8
  %84 = mul i64 %83, 31
  %85 = call i32 @bools(i32 noundef 8, i32 noundef 8)
  %86 = sext i32 %85 to i64
  %87 = add i64 %84, %86
  store i64 %87, ptr %6, align 8
  %88 = load i64, ptr %6, align 8
  %89 = mul i64 %88, 31
  %90 = load i32, ptr %4, align 4
  %91 = sext i32 %90 to i64
  %92 = add i64 %89, %91
  store i64 %92, ptr %6, align 8
  %93 = load i64, ptr %6, align 8
  %94 = mul i64 %93, 31
  %95 = load ptr, ptr %5, align 8
  %96 = getelementptr inbounds ptr, ptr %95, i64 0
  %97 = load ptr, ptr %96, align 8
  %98 = icmp ne ptr %97, null
  %99 = zext i1 %98 to i32
  %100 = sext i32 %99 to i64
  %101 = add i64 %94, %100
  store i64 %101, ptr %6, align 8
  %102 = load i64, ptr %6, align 8
  %103 = load i64, ptr %6, align 8
  %104 = lshr i64 %103, 17
  %105 = xor i64 %102, %104
  %106 = load i64, ptr %6, align 8
  %107 = lshr i64 %106, 41
  %108 = xor i64 %105, %107
  %109 = urem i64 %108, 251
  %110 = trunc i64 %109 to i32
  ret i32 %110
}

attributes #0 = { noinline nounwind optnone uwtable "frame-pointer"="all" "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { nocallback nofree nounwind willreturn memory(argmem: write) }
attributes #2 = { nocallback nofree nounwind willreturn memory(argmem: readwrite) }
attributes #3 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }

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
