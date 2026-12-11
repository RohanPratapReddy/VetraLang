; ModuleID = 'memory_builtins.c'
source_filename = "memory_builtins.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

@current = dso_local global i32 6, align 4

; Function Attrs: noinline nounwind optnone uwtable
define dso_local i32 @main() #0 {
  %1 = alloca i32, align 4
  %2 = alloca [64 x i8], align 16
  %3 = alloca [64 x i8], align 16
  %4 = alloca i32, align 4
  %5 = alloca i32, align 4
  %6 = alloca i32, align 4
  %7 = alloca i32, align 4
  %8 = alloca i32, align 4
  %9 = alloca i32, align 4
  store i32 0, ptr %1, align 4
  store i32 0, ptr %4, align 4
  br label %10

10:                                               ; preds = %20, %0
  %11 = load i32, ptr %4, align 4
  %12 = icmp slt i32 %11, 64
  br i1 %12, label %13, label %23

13:                                               ; preds = %10
  %14 = load i32, ptr %4, align 4
  %15 = mul nsw i32 %14, 7
  %16 = trunc i32 %15 to i8
  %17 = load i32, ptr %4, align 4
  %18 = sext i32 %17 to i64
  %19 = getelementptr inbounds [64 x i8], ptr %2, i64 0, i64 %18
  store i8 %16, ptr %19, align 1
  br label %20

20:                                               ; preds = %13
  %21 = load i32, ptr %4, align 4
  %22 = add nsw i32 %21, 1
  store i32 %22, ptr %4, align 4
  br label %10, !llvm.loop !6

23:                                               ; preds = %10
  %24 = getelementptr inbounds [64 x i8], ptr %3, i64 0, i64 0
  call void @llvm.memset.p0.i64(ptr align 16 %24, i8 -85, i64 64, i1 false)
  %25 = getelementptr inbounds [64 x i8], ptr %3, i64 0, i64 0
  %26 = getelementptr inbounds i8, ptr %25, i64 3
  %27 = getelementptr inbounds [64 x i8], ptr %2, i64 0, i64 0
  call void @llvm.memcpy.p0.p0.i64(ptr align 1 %26, ptr align 16 %27, i64 40, i1 false)
  %28 = getelementptr inbounds [64 x i8], ptr %3, i64 0, i64 0
  %29 = call i32 @mix(ptr noundef %28, i32 noundef 64)
  store i32 %29, ptr %5, align 4
  %30 = getelementptr inbounds [64 x i8], ptr %2, i64 0, i64 0
  %31 = getelementptr inbounds i8, ptr %30, i64 5
  %32 = getelementptr inbounds [64 x i8], ptr %2, i64 0, i64 0
  call void @llvm.memmove.p0.p0.i64(ptr align 1 %31, ptr align 16 %32, i64 30, i1 false)
  %33 = getelementptr inbounds [64 x i8], ptr %2, i64 0, i64 0
  %34 = call i32 @mix(ptr noundef %33, i32 noundef 64)
  %35 = load i32, ptr %5, align 4
  %36 = xor i32 %35, %34
  store i32 %36, ptr %5, align 4
  %37 = getelementptr inbounds [64 x i8], ptr %2, i64 0, i64 0
  %38 = getelementptr inbounds [64 x i8], ptr %2, i64 0, i64 0
  %39 = getelementptr inbounds i8, ptr %38, i64 9
  call void @llvm.memmove.p0.p0.i64(ptr align 16 %37, ptr align 1 %39, i64 40, i1 false)
  %40 = load i32, ptr %5, align 4
  %41 = mul i32 %40, 31
  %42 = getelementptr inbounds [64 x i8], ptr %2, i64 0, i64 0
  %43 = call i32 @mix(ptr noundef %42, i32 noundef 64)
  %44 = add i32 %41, %43
  store i32 %44, ptr %5, align 4
  %45 = load i32, ptr %5, align 4
  %46 = urem i32 %45, 17
  store i32 %46, ptr %6, align 4
  %47 = getelementptr inbounds [64 x i8], ptr %3, i64 0, i64 0
  %48 = getelementptr inbounds [64 x i8], ptr %2, i64 0, i64 0
  %49 = load i32, ptr %6, align 4
  %50 = sext i32 %49 to i64
  %51 = getelementptr inbounds i8, ptr %48, i64 %50
  %52 = load i32, ptr %6, align 4
  %53 = sext i32 %52 to i64
  call void @llvm.memcpy.p0.p0.i64(ptr align 16 %47, ptr align 1 %51, i64 %53, i1 false)
  %54 = getelementptr inbounds [64 x i8], ptr %2, i64 0, i64 0
  %55 = load i32, ptr %6, align 4
  %56 = trunc i32 %55 to i8
  %57 = load i32, ptr %6, align 4
  %58 = sext i32 %57 to i64
  call void @llvm.memset.p0.i64(ptr align 16 %54, i8 %56, i64 %58, i1 false)
  %59 = load i32, ptr %5, align 4
  %60 = mul i32 %59, 31
  %61 = getelementptr inbounds [64 x i8], ptr %3, i64 0, i64 0
  %62 = call i32 @mix(ptr noundef %61, i32 noundef 64)
  %63 = add i32 %60, %62
  %64 = getelementptr inbounds [64 x i8], ptr %2, i64 0, i64 0
  %65 = call i32 @mix(ptr noundef %64, i32 noundef 64)
  %66 = add i32 %63, %65
  store i32 %66, ptr %5, align 4
  %67 = getelementptr inbounds [64 x i8], ptr %3, i64 0, i64 0
  %68 = getelementptr inbounds [64 x i8], ptr %2, i64 0, i64 0
  call void @llvm.memcpy.p0.p0.i64(ptr align 16 %67, ptr align 16 %68, i64 0, i1 false)
  %69 = load i32, ptr %6, align 4
  %70 = icmp sgt i32 %69, 100
  %71 = zext i1 %70 to i32
  %72 = sext i32 %71 to i64
  %73 = icmp ne i64 %72, 0
  br i1 %73, label %74, label %75

74:                                               ; preds = %23
  unreachable

75:                                               ; preds = %23
  store i32 5, ptr %7, align 4
  store i32 -1, ptr %8, align 4
  store i32 1000, ptr %9, align 4
  %76 = load i32, ptr %7, align 4
  %77 = load i32, ptr @current, align 4
  %78 = mul i32 %77, 10
  %79 = add i32 %76, %78
  %80 = load i32, ptr %8, align 4
  %81 = call i32 @flip(i32 noundef %80)
  %82 = mul nsw i32 %81, 100
  %83 = add i32 %79, %82
  %84 = call i32 @flip(i32 noundef 1)
  %85 = icmp slt i32 %84, 0
  %86 = zext i1 %85 to i32
  %87 = mul nsw i32 %86, 1000
  %88 = add i32 %83, %87
  %89 = load i32, ptr %9, align 4
  %90 = add i32 %88, %89
  %91 = load i32, ptr @current, align 4
  %92 = icmp ugt i32 %91, -1
  %93 = zext i1 %92 to i32
  %94 = add i32 %90, %93
  %95 = load i32, ptr %8, align 4
  %96 = icmp slt i32 %95, 0
  %97 = zext i1 %96 to i32
  %98 = mul nsw i32 %97, 7
  %99 = add i32 %94, %98
  %100 = zext i32 %99 to i64
  %101 = add i64 %100, 4
  %102 = add i64 %101, 4
  %103 = load i32, ptr %5, align 4
  %104 = zext i32 %103 to i64
  %105 = add i64 %104, %102
  %106 = trunc i64 %105 to i32
  store i32 %106, ptr %5, align 4
  %107 = load i32, ptr @current, align 4
  switch i32 %107, label %114 [
    i32 0, label %108
    i32 6, label %111
  ]

108:                                              ; preds = %75
  %109 = load i32, ptr %5, align 4
  %110 = add i32 %109, 1
  store i32 %110, ptr %5, align 4
  br label %117

111:                                              ; preds = %75
  %112 = load i32, ptr %5, align 4
  %113 = add i32 %112, 2
  store i32 %113, ptr %5, align 4
  br label %117

114:                                              ; preds = %75
  %115 = load i32, ptr %5, align 4
  %116 = add i32 %115, 3
  store i32 %116, ptr %5, align 4
  br label %117

117:                                              ; preds = %114, %111, %108
  %118 = load i32, ptr %5, align 4
  %119 = urem i32 %118, 251
  ret i32 %119
}

; Function Attrs: nocallback nofree nounwind willreturn memory(argmem: write)
declare void @llvm.memset.p0.i64(ptr writeonly captures(none), i8, i64, i1 immarg) #1

; Function Attrs: nocallback nofree nounwind willreturn memory(argmem: readwrite)
declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #2

; Function Attrs: noinline nounwind optnone uwtable
define internal i32 @mix(ptr noundef %0, i32 noundef %1) #0 {
  %3 = alloca ptr, align 8
  %4 = alloca i32, align 4
  %5 = alloca i32, align 4
  %6 = alloca i32, align 4
  store ptr %0, ptr %3, align 8
  store i32 %1, ptr %4, align 4
  store i32 -2128831035, ptr %5, align 4
  store i32 0, ptr %6, align 4
  br label %7

7:                                                ; preds = %21, %2
  %8 = load i32, ptr %6, align 4
  %9 = load i32, ptr %4, align 4
  %10 = icmp slt i32 %8, %9
  br i1 %10, label %11, label %24

11:                                               ; preds = %7
  %12 = load i32, ptr %5, align 4
  %13 = load ptr, ptr %3, align 8
  %14 = load i32, ptr %6, align 4
  %15 = sext i32 %14 to i64
  %16 = getelementptr inbounds i8, ptr %13, i64 %15
  %17 = load i8, ptr %16, align 1
  %18 = zext i8 %17 to i32
  %19 = xor i32 %12, %18
  %20 = mul i32 %19, 16777619
  store i32 %20, ptr %5, align 4
  br label %21

21:                                               ; preds = %11
  %22 = load i32, ptr %6, align 4
  %23 = add nsw i32 %22, 1
  store i32 %23, ptr %6, align 4
  br label %7, !llvm.loop !8

24:                                               ; preds = %7
  %25 = load i32, ptr %5, align 4
  ret i32 %25
}

; Function Attrs: nocallback nofree nounwind willreturn memory(argmem: readwrite)
declare void @llvm.memmove.p0.p0.i64(ptr writeonly captures(none), ptr readonly captures(none), i64, i1 immarg) #2

; Function Attrs: noinline nounwind optnone uwtable
define internal i32 @flip(i32 noundef %0) #0 {
  %2 = alloca i32, align 4
  store i32 %0, ptr %2, align 4
  %3 = load i32, ptr %2, align 4
  %4 = sub nsw i32 0, %3
  ret i32 %4
}

attributes #0 = { noinline nounwind optnone uwtable "frame-pointer"="all" "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { nocallback nofree nounwind willreturn memory(argmem: write) }
attributes #2 = { nocallback nofree nounwind willreturn memory(argmem: readwrite) }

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
