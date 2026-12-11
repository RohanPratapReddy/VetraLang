; ModuleID = 'passed_by_copy.c'
source_filename = "passed_by_copy.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

%struct.big = type { i64, i64, i64, [8 x i32] }

@sizes = dso_local global [6 x i64] [i64 0, i64 1, i64 13, i64 255, i64 700, i64 1900], align 16
@pick = dso_local global ptr @change, align 8
@room = internal global [4096 x i8] zeroinitializer, align 16

; Function Attrs: noinline nounwind optnone uwtable
define dso_local i64 @change(ptr noundef byval(%struct.big) align 8 %0, i32 noundef %1) #0 {
  %3 = alloca i32, align 4
  store i32 %1, ptr %3, align 4
  %4 = load i32, ptr %3, align 4
  %5 = sext i32 %4 to i64
  %6 = getelementptr inbounds nuw %struct.big, ptr %0, i32 0, i32 0
  %7 = load i64, ptr %6, align 8
  %8 = add nsw i64 %7, %5
  store i64 %8, ptr %6, align 8
  %9 = getelementptr inbounds nuw %struct.big, ptr %0, i32 0, i32 3
  %10 = load i32, ptr %3, align 4
  %11 = and i32 %10, 7
  %12 = sext i32 %11 to i64
  %13 = getelementptr inbounds [8 x i32], ptr %9, i64 0, i64 %12
  %14 = load i32, ptr %13, align 4
  %15 = add nsw i32 %14, 3
  store i32 %15, ptr %13, align 4
  %16 = getelementptr inbounds nuw %struct.big, ptr %0, i32 0, i32 0
  %17 = load i64, ptr %16, align 8
  %18 = getelementptr inbounds nuw %struct.big, ptr %0, i32 0, i32 3
  %19 = load i32, ptr %3, align 4
  %20 = and i32 %19, 7
  %21 = sext i32 %20 to i64
  %22 = getelementptr inbounds [8 x i32], ptr %18, i64 0, i64 %21
  %23 = load i32, ptr %22, align 4
  %24 = sext i32 %23 to i64
  %25 = add nsw i64 %17, %24
  %26 = getelementptr inbounds nuw %struct.big, ptr %0, i32 0, i32 2
  %27 = load i64, ptr %26, align 8
  %28 = add nsw i64 %25, %27
  ret i64 %28
}

; Function Attrs: noinline nounwind optnone uwtable
define dso_local i64 @both(ptr noundef byval(%struct.big) align 8 %0, ptr noundef byval(%struct.big) align 8 %1) #0 {
  %3 = getelementptr inbounds nuw %struct.big, ptr %1, i32 0, i32 1
  %4 = load i64, ptr %3, align 8
  %5 = getelementptr inbounds nuw %struct.big, ptr %0, i32 0, i32 1
  %6 = load i64, ptr %5, align 8
  %7 = add nsw i64 %6, %4
  store i64 %7, ptr %5, align 8
  %8 = getelementptr inbounds nuw %struct.big, ptr %0, i32 0, i32 1
  %9 = load i64, ptr %8, align 8
  %10 = getelementptr inbounds nuw %struct.big, ptr %1, i32 0, i32 1
  %11 = load i64, ptr %10, align 8
  %12 = add nsw i64 %11, %9
  store i64 %12, ptr %10, align 8
  %13 = getelementptr inbounds nuw %struct.big, ptr %0, i32 0, i32 1
  %14 = load i64, ptr %13, align 8
  %15 = mul nsw i64 %14, 7
  %16 = getelementptr inbounds nuw %struct.big, ptr %1, i32 0, i32 1
  %17 = load i64, ptr %16, align 8
  %18 = add nsw i64 %15, %17
  ret i64 %18
}

; Function Attrs: noinline nounwind optnone uwtable
define dso_local i32 @main() #0 {
  %1 = alloca i32, align 4
  %2 = alloca %struct.big, align 8
  %3 = alloca i64, align 8
  %4 = alloca i32, align 4
  %5 = alloca i32, align 4
  store i32 0, ptr %1, align 4
  call void @llvm.memset.p0.i64(ptr align 8 %2, i8 0, i64 56, i1 false)
  %6 = getelementptr inbounds %struct.big, ptr %2, i32 0, i32 0
  store i64 1, ptr %6, align 8
  %7 = getelementptr inbounds %struct.big, ptr %2, i32 0, i32 1
  store i64 2, ptr %7, align 8
  %8 = getelementptr inbounds %struct.big, ptr %2, i32 0, i32 2
  store i64 3, ptr %8, align 8
  %9 = getelementptr inbounds %struct.big, ptr %2, i32 0, i32 3
  %10 = getelementptr inbounds [8 x i32], ptr %9, i32 0, i32 0
  store i32 4, ptr %10, align 8
  %11 = getelementptr inbounds [8 x i32], ptr %9, i32 0, i32 1
  store i32 5, ptr %11, align 4
  %12 = getelementptr inbounds [8 x i32], ptr %9, i32 0, i32 2
  store i32 6, ptr %12, align 8
  store i64 -3750763034362895579, ptr %3, align 8
  store i32 0, ptr %4, align 4
  br label %13

13:                                               ; preds = %33, %0
  %14 = load i32, ptr %4, align 4
  %15 = icmp slt i32 %14, 9
  br i1 %15, label %16, label %36

16:                                               ; preds = %13
  %17 = load i64, ptr %3, align 8
  %18 = mul i64 %17, 31
  %19 = load i32, ptr %4, align 4
  %20 = call i64 @change(ptr noundef byval(%struct.big) align 8 %2, i32 noundef %19)
  %21 = add i64 %18, %20
  %22 = getelementptr inbounds nuw %struct.big, ptr %2, i32 0, i32 0
  %23 = load i64, ptr %22, align 8
  %24 = add i64 %21, %23
  %25 = getelementptr inbounds nuw %struct.big, ptr %2, i32 0, i32 3
  %26 = load i32, ptr %4, align 4
  %27 = and i32 %26, 7
  %28 = sext i32 %27 to i64
  %29 = getelementptr inbounds [8 x i32], ptr %25, i64 0, i64 %28
  %30 = load i32, ptr %29, align 4
  %31 = sext i32 %30 to i64
  %32 = add i64 %24, %31
  store i64 %32, ptr %3, align 8
  br label %33

33:                                               ; preds = %16
  %34 = load i32, ptr %4, align 4
  %35 = add nsw i32 %34, 1
  store i32 %35, ptr %4, align 4
  br label %13, !llvm.loop !6

36:                                               ; preds = %13
  %37 = load i64, ptr %3, align 8
  %38 = mul i64 %37, 31
  %39 = load ptr, ptr @pick, align 8
  %40 = call i64 %39(ptr noundef byval(%struct.big) align 8 %2, i32 noundef 2)
  %41 = add i64 %38, %40
  %42 = getelementptr inbounds nuw %struct.big, ptr %2, i32 0, i32 0
  %43 = load i64, ptr %42, align 8
  %44 = add i64 %41, %43
  store i64 %44, ptr %3, align 8
  %45 = load i64, ptr %3, align 8
  %46 = mul i64 %45, 31
  %47 = call i64 @both(ptr noundef byval(%struct.big) align 8 %2, ptr noundef byval(%struct.big) align 8 %2)
  %48 = add i64 %46, %47
  %49 = getelementptr inbounds nuw %struct.big, ptr %2, i32 0, i32 1
  %50 = load i64, ptr %49, align 8
  %51 = add i64 %48, %50
  store i64 %51, ptr %3, align 8
  store i32 0, ptr %5, align 4
  br label %52

52:                                               ; preds = %65, %36
  %53 = load i32, ptr %5, align 4
  %54 = icmp slt i32 %53, 6
  br i1 %54, label %55, label %68

55:                                               ; preds = %52
  %56 = load i64, ptr %3, align 8
  %57 = load i32, ptr %5, align 4
  %58 = sext i32 %57 to i64
  %59 = getelementptr inbounds [6 x i64], ptr @sizes, i64 0, i64 %58
  %60 = load i64, ptr %59, align 8
  %61 = load i32, ptr %5, align 4
  %62 = mul nsw i32 17, %61
  %63 = add nsw i32 %62, 3
  %64 = call i64 @blocks(i64 noundef %56, i64 noundef %60, i32 noundef %63)
  store i64 %64, ptr %3, align 8
  br label %65

65:                                               ; preds = %55
  %66 = load i32, ptr %5, align 4
  %67 = add nsw i32 %66, 1
  store i32 %67, ptr %5, align 4
  br label %52, !llvm.loop !8

68:                                               ; preds = %52
  call void @llvm.memset.p0.i64(ptr align 16 @room, i8 90, i64 700, i1 false)
  %69 = load i64, ptr %3, align 8
  %70 = call i64 @mix(i64 noundef %69)
  store i64 %70, ptr %3, align 8
  %71 = load i64, ptr %3, align 8
  %72 = urem i64 %71, 251
  %73 = trunc i64 %72 to i32
  ret i32 %73
}

; Function Attrs: nocallback nofree nounwind willreturn memory(argmem: write)
declare void @llvm.memset.p0.i64(ptr writeonly captures(none), i8, i64, i1 immarg) #1

; Function Attrs: noinline nounwind optnone uwtable
define internal i64 @blocks(i64 noundef %0, i64 noundef %1, i32 noundef %2) #0 {
  %4 = alloca i64, align 8
  %5 = alloca i64, align 8
  %6 = alloca i32, align 4
  %7 = alloca i64, align 8
  store i64 %0, ptr %4, align 8
  store i64 %1, ptr %5, align 8
  store i32 %2, ptr %6, align 4
  %8 = load i32, ptr %6, align 4
  %9 = trunc i32 %8 to i8
  %10 = load i64, ptr %5, align 8
  call void @llvm.memset.p0.i64(ptr align 16 @room, i8 %9, i64 %10, i1 false)
  store i64 0, ptr %7, align 8
  br label %11

11:                                               ; preds = %24, %3
  %12 = load i64, ptr %7, align 8
  %13 = load i64, ptr %5, align 8
  %14 = icmp ult i64 %12, %13
  br i1 %14, label %15, label %27

15:                                               ; preds = %11
  %16 = load i64, ptr %7, align 8
  %17 = mul i64 %16, 7
  %18 = load i32, ptr %6, align 4
  %19 = sext i32 %18 to i64
  %20 = add i64 %17, %19
  %21 = trunc i64 %20 to i8
  %22 = load i64, ptr %7, align 8
  %23 = getelementptr inbounds nuw [4096 x i8], ptr @room, i64 0, i64 %22
  store i8 %21, ptr %23, align 1
  br label %24

24:                                               ; preds = %15
  %25 = load i64, ptr %7, align 8
  %26 = add i64 %25, 1
  store i64 %26, ptr %7, align 8
  br label %11, !llvm.loop !9

27:                                               ; preds = %11
  %28 = load i64, ptr %5, align 8
  call void @llvm.memmove.p0.p0.i64(ptr align 1 getelementptr inbounds (i8, ptr @room, i64 7), ptr align 16 @room, i64 %28, i1 false)
  %29 = load i64, ptr %4, align 8
  %30 = call i64 @mix(i64 noundef %29)
  store i64 %30, ptr %4, align 8
  %31 = load i64, ptr %5, align 8
  call void @llvm.memmove.p0.p0.i64(ptr align 16 @room, ptr align 1 getelementptr inbounds (i8, ptr @room, i64 13), i64 %31, i1 false)
  %32 = load i64, ptr %4, align 8
  %33 = call i64 @mix(i64 noundef %32)
  store i64 %33, ptr %4, align 8
  %34 = load i64, ptr %5, align 8
  call void @llvm.memcpy.p0.p0.i64(ptr align 1 getelementptr inbounds (i8, ptr @room, i64 2048), ptr align 16 @room, i64 %34, i1 false)
  %35 = load i64, ptr %4, align 8
  %36 = call i64 @mix(i64 noundef %35)
  store i64 %36, ptr %4, align 8
  %37 = load i32, ptr %6, align 4
  %38 = add nsw i32 %37, 1
  %39 = trunc i32 %38 to i8
  %40 = load i64, ptr %5, align 8
  call void @llvm.memset.p0.i64(ptr align 1 getelementptr inbounds (i8, ptr @room, i64 1), i8 %39, i64 %40, i1 false)
  %41 = load i64, ptr %4, align 8
  %42 = call i64 @mix(i64 noundef %41)
  ret i64 %42
}

; Function Attrs: noinline nounwind optnone uwtable
define internal i64 @mix(i64 noundef %0) #0 {
  %2 = alloca i64, align 8
  %3 = alloca i32, align 4
  store i64 %0, ptr %2, align 8
  store i32 0, ptr %3, align 4
  br label %4

4:                                                ; preds = %16, %1
  %5 = load i32, ptr %3, align 4
  %6 = icmp slt i32 %5, 4096
  br i1 %6, label %7, label %19

7:                                                ; preds = %4
  %8 = load i64, ptr %2, align 8
  %9 = load i32, ptr %3, align 4
  %10 = sext i32 %9 to i64
  %11 = getelementptr inbounds [4096 x i8], ptr @room, i64 0, i64 %10
  %12 = load i8, ptr %11, align 1
  %13 = zext i8 %12 to i64
  %14 = xor i64 %8, %13
  %15 = mul i64 %14, 1099511628211
  store i64 %15, ptr %2, align 8
  br label %16

16:                                               ; preds = %7
  %17 = load i32, ptr %3, align 4
  %18 = add nsw i32 %17, 1
  store i32 %18, ptr %3, align 4
  br label %4, !llvm.loop !10

19:                                               ; preds = %4
  %20 = load i64, ptr %2, align 8
  ret i64 %20
}

; Function Attrs: nocallback nofree nounwind willreturn memory(argmem: readwrite)
declare void @llvm.memmove.p0.p0.i64(ptr writeonly captures(none), ptr readonly captures(none), i64, i1 immarg) #2

; Function Attrs: nocallback nofree nounwind willreturn memory(argmem: readwrite)
declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #2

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
!9 = distinct !{!9, !7}
!10 = distinct !{!10, !7}
