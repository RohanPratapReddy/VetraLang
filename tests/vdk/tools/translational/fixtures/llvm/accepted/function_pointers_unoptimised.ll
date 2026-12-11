; ModuleID = 'function_pointers.c'
source_filename = "function_pointers.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

%struct.op = type { ptr, ptr, ptr }

@__const.main.local = private unnamed_addr constant [2 x ptr] [ptr @add, ptr @mul], align 16
@ops = internal global [3 x %struct.op] [%struct.op { ptr @.str, ptr @add, ptr @sub }, %struct.op { ptr @.str.1, ptr @sub, ptr @mul }, %struct.op { ptr @.str.2, ptr @mul, ptr @add }], align 16
@hook = internal global ptr @bump, align 8
@table = internal global [4 x ptr] [ptr @add, ptr @sub, ptr @mul, ptr null], align 16
@.str = private unnamed_addr constant [4 x i8] c"add\00", align 1
@.str.1 = private unnamed_addr constant [4 x i8] c"sub\00", align 1
@.str.2 = private unnamed_addr constant [4 x i8] c"mul\00", align 1

; Function Attrs: noinline nounwind optnone uwtable
define dso_local i32 @main() #0 {
  %1 = alloca i32, align 4
  %2 = alloca i32, align 4
  %3 = alloca i32, align 4
  %4 = alloca ptr, align 8
  %5 = alloca ptr, align 8
  %6 = alloca [2 x ptr], align 16
  store i32 0, ptr %1, align 4
  store i32 0, ptr %2, align 4
  store i32 0, ptr %3, align 4
  br label %7

7:                                                ; preds = %90, %0
  %8 = load i32, ptr %3, align 4
  %9 = icmp slt i32 %8, 9
  br i1 %9, label %10, label %93

10:                                               ; preds = %7
  %11 = load i32, ptr %3, align 4
  %12 = call ptr @pick(i32 noundef %11)
  store ptr %12, ptr %4, align 8
  store ptr %4, ptr %5, align 8
  call void @llvm.memcpy.p0.p0.i64(ptr align 16 %6, ptr align 16 @__const.main.local, i64 16, i1 false)
  %13 = load i32, ptr %2, align 4
  %14 = mul nsw i32 %13, 3
  %15 = load ptr, ptr %4, align 8
  %16 = load i32, ptr %3, align 4
  %17 = call i32 @apply(ptr noundef %15, i32 noundef %16, i32 noundef 7)
  %18 = add nsw i32 %14, %17
  %19 = load ptr, ptr %5, align 8
  %20 = load ptr, ptr %19, align 8
  %21 = load i32, ptr %3, align 4
  %22 = call i32 %20(i32 noundef 2, i32 noundef %21)
  %23 = add nsw i32 %18, %22
  %24 = load ptr, ptr %5, align 8
  %25 = load ptr, ptr %24, align 8
  %26 = load i32, ptr %3, align 4
  %27 = load i32, ptr %3, align 4
  %28 = call i32 %25(i32 noundef %26, i32 noundef %27)
  %29 = add nsw i32 %23, %28
  store i32 %29, ptr %2, align 4
  %30 = load i32, ptr %3, align 4
  %31 = srem i32 %30, 3
  %32 = sext i32 %31 to i64
  %33 = getelementptr inbounds [3 x %struct.op], ptr @ops, i64 0, i64 %32
  %34 = getelementptr inbounds nuw %struct.op, ptr %33, i32 0, i32 1
  %35 = load ptr, ptr %34, align 8
  %36 = load i32, ptr %3, align 4
  %37 = call i32 %35(i32 noundef %36, i32 noundef 3)
  %38 = load i32, ptr %3, align 4
  %39 = srem i32 %38, 3
  %40 = sext i32 %39 to i64
  %41 = getelementptr inbounds [3 x %struct.op], ptr @ops, i64 0, i64 %40
  %42 = getelementptr inbounds nuw %struct.op, ptr %41, i32 0, i32 2
  %43 = load ptr, ptr %42, align 8
  %44 = load i32, ptr %3, align 4
  %45 = call i32 %43(i32 noundef 5, i32 noundef %44)
  %46 = add nsw i32 %37, %45
  %47 = load i32, ptr %3, align 4
  %48 = srem i32 %47, 3
  %49 = sext i32 %48 to i64
  %50 = getelementptr inbounds [3 x %struct.op], ptr @ops, i64 0, i64 %49
  %51 = getelementptr inbounds nuw %struct.op, ptr %50, i32 0, i32 0
  %52 = load ptr, ptr %51, align 8
  %53 = call i32 @name_sum(ptr noundef %52)
  %54 = add nsw i32 %46, %53
  %55 = load i32, ptr %2, align 4
  %56 = add nsw i32 %55, %54
  store i32 %56, ptr %2, align 4
  %57 = load i32, ptr %3, align 4
  %58 = and i32 %57, 1
  %59 = sext i32 %58 to i64
  %60 = getelementptr inbounds [2 x ptr], ptr %6, i64 0, i64 %59
  %61 = load ptr, ptr %60, align 8
  %62 = load i32, ptr %3, align 4
  %63 = call i32 %61(i32 noundef %62, i32 noundef 9)
  %64 = load i32, ptr %3, align 4
  %65 = call i32 @add(i32 noundef 1, i32 noundef %64)
  %66 = add nsw i32 %63, %65
  %67 = load i32, ptr %3, align 4
  %68 = call i32 @sub(i32 noundef 40, i32 noundef %67)
  %69 = add nsw i32 %66, %68
  %70 = load i32, ptr %2, align 4
  %71 = add nsw i32 %70, %69
  store i32 %71, ptr %2, align 4
  %72 = load ptr, ptr @hook, align 8
  call void %72(ptr noundef %2)
  %73 = load ptr, ptr %4, align 8
  %74 = icmp eq ptr %73, @add
  br i1 %74, label %75, label %78

75:                                               ; preds = %10
  %76 = load i32, ptr %2, align 4
  %77 = add nsw i32 %76, 5
  store i32 %77, ptr %2, align 4
  br label %78

78:                                               ; preds = %75, %10
  %79 = load ptr, ptr %4, align 8
  %80 = icmp ne ptr %79, null
  br i1 %80, label %81, label %87

81:                                               ; preds = %78
  %82 = load ptr, ptr getelementptr inbounds ([4 x ptr], ptr @table, i64 0, i64 3), align 8
  %83 = icmp eq ptr %82, null
  br i1 %83, label %84, label %87

84:                                               ; preds = %81
  %85 = load i32, ptr %2, align 4
  %86 = add nsw i32 %85, 1
  store i32 %86, ptr %2, align 4
  br label %87

87:                                               ; preds = %84, %81, %78
  %88 = load i32, ptr %2, align 4
  %89 = srem i32 %88, 1000003
  store i32 %89, ptr %2, align 4
  br label %90

90:                                               ; preds = %87
  %91 = load i32, ptr %3, align 4
  %92 = add nsw i32 %91, 1
  store i32 %92, ptr %3, align 4
  br label %7, !llvm.loop !6

93:                                               ; preds = %7
  %94 = load i32, ptr %2, align 4
  %95 = srem i32 %94, 253
  ret i32 %95
}

; Function Attrs: noinline nounwind optnone uwtable
define internal ptr @pick(i32 noundef %0) #0 {
  %2 = alloca i32, align 4
  store i32 %0, ptr %2, align 4
  %3 = load i32, ptr %2, align 4
  %4 = srem i32 %3, 3
  %5 = sext i32 %4 to i64
  %6 = getelementptr inbounds [4 x ptr], ptr @table, i64 0, i64 %5
  %7 = load ptr, ptr %6, align 8
  ret ptr %7
}

; Function Attrs: noinline nounwind optnone uwtable
define internal i32 @add(i32 noundef %0, i32 noundef %1) #0 {
  %3 = alloca i32, align 4
  %4 = alloca i32, align 4
  store i32 %0, ptr %3, align 4
  store i32 %1, ptr %4, align 4
  %5 = load i32, ptr %3, align 4
  %6 = load i32, ptr %4, align 4
  %7 = add nsw i32 %5, %6
  ret i32 %7
}

; Function Attrs: noinline nounwind optnone uwtable
define internal i32 @mul(i32 noundef %0, i32 noundef %1) #0 {
  %3 = alloca i32, align 4
  %4 = alloca i32, align 4
  store i32 %0, ptr %3, align 4
  store i32 %1, ptr %4, align 4
  %5 = load i32, ptr %3, align 4
  %6 = load i32, ptr %4, align 4
  %7 = mul nsw i32 %5, %6
  ret i32 %7
}

; Function Attrs: nocallback nofree nounwind willreturn memory(argmem: readwrite)
declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1

; Function Attrs: noinline nounwind optnone uwtable
define internal i32 @apply(ptr noundef %0, i32 noundef %1, i32 noundef %2) #0 {
  %4 = alloca ptr, align 8
  %5 = alloca i32, align 4
  %6 = alloca i32, align 4
  store ptr %0, ptr %4, align 8
  store i32 %1, ptr %5, align 4
  store i32 %2, ptr %6, align 4
  %7 = load ptr, ptr %4, align 8
  %8 = load i32, ptr %5, align 4
  %9 = load i32, ptr %6, align 4
  %10 = call i32 %7(i32 noundef %8, i32 noundef %9)
  ret i32 %10
}

; Function Attrs: noinline nounwind optnone uwtable
define internal i32 @name_sum(ptr noundef %0) #0 {
  %2 = alloca ptr, align 8
  %3 = alloca i32, align 4
  store ptr %0, ptr %2, align 8
  store i32 0, ptr %3, align 4
  br label %4

4:                                                ; preds = %8, %1
  %5 = load ptr, ptr %2, align 8
  %6 = load i8, ptr %5, align 1
  %7 = icmp ne i8 %6, 0
  br i1 %7, label %8, label %16

8:                                                ; preds = %4
  %9 = load i32, ptr %3, align 4
  %10 = mul nsw i32 %9, 7
  %11 = load ptr, ptr %2, align 8
  %12 = getelementptr inbounds nuw i8, ptr %11, i32 1
  store ptr %12, ptr %2, align 8
  %13 = load i8, ptr %11, align 1
  %14 = sext i8 %13 to i32
  %15 = add nsw i32 %10, %14
  store i32 %15, ptr %3, align 4
  br label %4, !llvm.loop !8

16:                                               ; preds = %4
  %17 = load i32, ptr %3, align 4
  ret i32 %17
}

; Function Attrs: noinline nounwind optnone uwtable
define internal i32 @sub(i32 noundef %0, i32 noundef %1) #0 {
  %3 = alloca i32, align 4
  %4 = alloca i32, align 4
  store i32 %0, ptr %3, align 4
  store i32 %1, ptr %4, align 4
  %5 = load i32, ptr %3, align 4
  %6 = load i32, ptr %4, align 4
  %7 = sub nsw i32 %5, %6
  ret i32 %7
}

; Function Attrs: noinline nounwind optnone uwtable
define internal void @bump(ptr noundef %0) #0 {
  %2 = alloca ptr, align 8
  store ptr %0, ptr %2, align 8
  %3 = load ptr, ptr %2, align 8
  %4 = load i32, ptr %3, align 4
  %5 = add nsw i32 %4, 1
  store i32 %5, ptr %3, align 4
  ret void
}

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
