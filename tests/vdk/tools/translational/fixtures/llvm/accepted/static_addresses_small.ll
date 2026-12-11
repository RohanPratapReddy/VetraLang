; ModuleID = 'static_addresses.c'
source_filename = "static_addresses.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

@cells = internal global [8 x i32] [i32 1, i32 2, i32 3, i32 4, i32 5, i32 6, i32 7, i32 8], align 16
@third = dso_local local_unnamed_addr global ptr getelementptr inbounds nuw (i8, ptr @cells, i64 8), align 8
@past = dso_local local_unnamed_addr global ptr getelementptr inbounds nuw (i8, ptr @cells, i64 32), align 8
@middle = dso_local local_unnamed_addr global ptr getelementptr inbounds nuw (i8, ptr @cells, i64 16), align 8
@start = dso_local local_unnamed_addr global ptr @cells, align 8
@nothing = dso_local local_unnamed_addr global ptr null, align 8
@field = dso_local local_unnamed_addr global ptr @c, align 8
@.str = private unnamed_addr constant [4 x i8] c"one\00", align 1
@.str.1 = private unnamed_addr constant [4 x i8] c"two\00", align 1
@.str.2 = private unnamed_addr constant [6 x i8] c"three\00", align 1
@words = dso_local local_unnamed_addr global [3 x ptr] [ptr @.str, ptr @.str.1, ptr @.str.2], align 16
@.str.3 = private unnamed_addr constant [7 x i8] c"abcdef\00", align 1
@letter = dso_local local_unnamed_addr global ptr getelementptr inbounds nuw (i8, ptr @.str.3, i64 2), align 8
@main.cursor = internal unnamed_addr global ptr getelementptr inbounds nuw (i8, ptr @cells, i64 4), align 8
@.str.4 = private unnamed_addr constant [6 x i8] c"third\00", align 1
@c = internal global { i32, [4 x i8], ptr, ptr } { i32 3, [4 x i8] zeroinitializer, ptr null, ptr @.str.4 }, align 8
@.str.6 = private unnamed_addr constant [6 x i8] c"first\00", align 1
@a = internal unnamed_addr constant { i32, [4 x i8], ptr, ptr } { i32 1, [4 x i8] zeroinitializer, ptr @b, ptr @.str.6 }, align 8
@.str.8 = private unnamed_addr constant [7 x i8] c"second\00", align 1
@b = internal global { i32, [4 x i8], ptr, ptr } { i32 2, [4 x i8] zeroinitializer, ptr @c, ptr @.str.8 }, align 8

; Function Attrs: nofree norecurse nosync nounwind optsize memory(readwrite, inaccessiblemem: none) uwtable
define dso_local range(i32 -250, 251) i32 @main() local_unnamed_addr #0 {
  br label %1

1:                                                ; preds = %1, %0
  %2 = phi ptr [ @a, %0 ], [ %13, %1 ]
  %3 = phi i32 [ 0, %0 ], [ %11, %1 ]
  %4 = mul nsw i32 %3, 10
  %5 = load i32, ptr %2, align 8, !tbaa !5
  %6 = add nsw i32 %5, %4
  %7 = getelementptr inbounds nuw i8, ptr %2, i64 16
  %8 = load ptr, ptr %7, align 8, !tbaa !13
  %9 = load i8, ptr %8, align 1, !tbaa !14
  %10 = sext i8 %9 to i32
  %11 = add nsw i32 %6, %10
  %12 = getelementptr inbounds nuw i8, ptr %2, i64 8
  %13 = load ptr, ptr %12, align 8, !tbaa !15
  %14 = icmp eq ptr %13, null
  br i1 %14, label %15, label %1, !llvm.loop !16

15:                                               ; preds = %1
  %16 = mul nsw i32 %11, 7
  %17 = load ptr, ptr @third, align 8, !tbaa !19
  %18 = load i32, ptr %17, align 4, !tbaa !21
  %19 = load ptr, ptr @past, align 8, !tbaa !19
  %20 = load ptr, ptr @start, align 8, !tbaa !19
  %21 = ptrtoint ptr %19 to i64
  %22 = ptrtoint ptr %20 to i64
  %23 = sub i64 %21, %22
  %24 = lshr exact i64 %23, 2
  %25 = trunc i64 %24 to i32
  %26 = load ptr, ptr @middle, align 8, !tbaa !19
  %27 = load i32, ptr %26, align 4, !tbaa !21
  %28 = load ptr, ptr @field, align 8, !tbaa !19
  %29 = load i32, ptr %28, align 4, !tbaa !21
  %30 = load ptr, ptr @main.cursor, align 8, !tbaa !19
  %31 = getelementptr inbounds nuw i8, ptr %30, i64 4
  store ptr %31, ptr @main.cursor, align 8, !tbaa !19
  %32 = load i32, ptr %30, align 4, !tbaa !21
  %33 = load i32, ptr %31, align 4, !tbaa !21
  %34 = load ptr, ptr @letter, align 8, !tbaa !22
  %35 = load i8, ptr %34, align 1, !tbaa !14
  %36 = sext i8 %35 to i32
  %37 = add i32 %18, %16
  %38 = add i32 %37, %27
  %39 = add i32 %38, %25
  %40 = add i32 %39, %29
  %41 = add i32 %40, %32
  %42 = add i32 %41, %33
  %43 = add i32 %42, %36
  br label %48

44:                                               ; preds = %48
  store i32 40, ptr %17, align 4, !tbaa !21
  %45 = load i32, ptr getelementptr inbounds nuw (i8, ptr @cells, i64 8), align 8, !tbaa !21
  %46 = add nsw i32 %45, %57
  %47 = srem i32 %46, 251
  ret i32 %47

48:                                               ; preds = %15, %48
  %49 = phi i64 [ 0, %15 ], [ %58, %48 ]
  %50 = phi i32 [ %43, %15 ], [ %57, %48 ]
  %51 = mul nsw i32 %50, 3
  %52 = getelementptr inbounds nuw [3 x ptr], ptr @words, i64 0, i64 %49
  %53 = load ptr, ptr %52, align 8, !tbaa !22
  %54 = getelementptr inbounds nuw i8, ptr %53, i64 1
  %55 = load i8, ptr %54, align 1, !tbaa !14
  %56 = sext i8 %55 to i32
  %57 = add nsw i32 %51, %56
  %58 = add nuw nsw i64 %49, 1
  %59 = icmp eq i64 %58, 3
  br i1 %59, label %44, label %48, !llvm.loop !23
}

attributes #0 = { nofree norecurse nosync nounwind optsize memory(readwrite, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }

!llvm.module.flags = !{!0, !1, !2, !3}
!llvm.ident = !{!4}

!0 = !{i32 1, !"wchar_size", i32 4}
!1 = !{i32 8, !"PIC Level", i32 2}
!2 = !{i32 7, !"PIE Level", i32 2}
!3 = !{i32 7, !"uwtable", i32 2}
!4 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!5 = !{!6, !7, i64 0}
!6 = !{!"node", !7, i64 0, !10, i64 8, !12, i64 16}
!7 = !{!"int", !8, i64 0}
!8 = !{!"omnipotent char", !9, i64 0}
!9 = !{!"Simple C/C++ TBAA"}
!10 = !{!"p1 _ZTS4node", !11, i64 0}
!11 = !{!"any pointer", !8, i64 0}
!12 = !{!"p1 omnipotent char", !11, i64 0}
!13 = !{!6, !12, i64 16}
!14 = !{!8, !8, i64 0}
!15 = !{!6, !10, i64 8}
!16 = distinct !{!16, !17, !18}
!17 = !{!"llvm.loop.mustprogress"}
!18 = !{!"llvm.loop.unroll.disable"}
!19 = !{!20, !20, i64 0}
!20 = !{!"p1 int", !11, i64 0}
!21 = !{!7, !7, i64 0}
!22 = !{!12, !12, i64 0}
!23 = distinct !{!23, !17, !18}
