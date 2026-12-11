; ModuleID = 'statements.c'
source_filename = "statements.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

%struct.point = type { i32, i32 }
%union.anon = type { i32 }

@grid = dso_local local_unnamed_addr global [3 x [4 x i32]] [[4 x i32] [i32 1, i32 2, i32 3, i32 4], [4 x i32] [i32 5, i32 6, i32 0, i32 0], [4 x i32] [i32 9, i32 0, i32 0, i32 0]], align 16
@counter = dso_local local_unnamed_addr global i32 0, align 4
@boxes = internal unnamed_addr global [2 x { [8 x i8], %struct.point, %struct.point, i64, i8, [3 x i8], %union.anon }] [{ [8 x i8], %struct.point, %struct.point, i64, i8, [3 x i8], %union.anon } { [8 x i8] c"one\00\00\00\00\00", %struct.point { i32 1, i32 2 }, %struct.point { i32 5, i32 9 }, i64 0, i8 3, [3 x i8] zeroinitializer, %union.anon { i32 7 } }, { [8 x i8], %struct.point, %struct.point, i64, i8, [3 x i8], %union.anon } { [8 x i8] c"two\00\00\00\00\00", %struct.point { i32 -4, i32 -4 }, %struct.point { i32 4, i32 4 }, i64 0, i8 -6, [3 x i8] zeroinitializer, %union.anon zeroinitializer }], align 16
@next.n = internal unnamed_addr global i32 10, align 4
@switch.table.main = private unnamed_addr constant [10 x i64] [i64 9, i64 -1, i64 -1, i64 1, i64 -1, i64 -1, i64 -1, i64 -1, i64 5, i64 3], align 8

; Function Attrs: nofree norecurse nosync nounwind optsize memory(readwrite, argmem: read, inaccessiblemem: none) uwtable
define dso_local range(i32 0, 251) i32 @main(i32 noundef %0, ptr noundef readonly captures(none) %1) local_unnamed_addr #0 {
  %3 = load i32, ptr getelementptr inbounds nuw (i8, ptr @boxes, i64 16), align 16, !tbaa !5
  %4 = load i32, ptr getelementptr inbounds nuw (i8, ptr @boxes, i64 8), align 8, !tbaa !12
  %5 = sub nsw i32 %3, %4
  %6 = sext i32 %5 to i64
  %7 = load i32, ptr getelementptr inbounds nuw (i8, ptr @boxes, i64 20), align 4, !tbaa !13
  %8 = load i32, ptr getelementptr inbounds nuw (i8, ptr @boxes, i64 12), align 4, !tbaa !14
  %9 = sub nsw i32 %7, %8
  %10 = sext i32 %9 to i64
  %11 = mul nsw i64 %10, %6
  store i64 %11, ptr getelementptr inbounds nuw (i8, ptr @boxes, i64 24), align 8, !tbaa !15
  %12 = load i32, ptr @counter, align 4, !tbaa !16
  %13 = load i32, ptr getelementptr inbounds nuw (i8, ptr @boxes, i64 56), align 8, !tbaa !5
  %14 = load i32, ptr getelementptr inbounds nuw (i8, ptr @boxes, i64 48), align 16, !tbaa !12
  %15 = sub nsw i32 %13, %14
  %16 = sext i32 %15 to i64
  %17 = load i32, ptr getelementptr inbounds nuw (i8, ptr @boxes, i64 60), align 4, !tbaa !13
  %18 = load i32, ptr getelementptr inbounds nuw (i8, ptr @boxes, i64 52), align 4, !tbaa !14
  %19 = sub nsw i32 %17, %18
  %20 = sext i32 %19 to i64
  %21 = mul nsw i64 %20, %16
  store i64 %21, ptr getelementptr inbounds nuw (i8, ptr @boxes, i64 64), align 16, !tbaa !15
  %22 = add i32 %12, 6
  store i32 %22, ptr @counter, align 4, !tbaa !16
  %23 = mul i64 %11, 31
  %24 = add i64 %23, 16337
  %25 = add i64 %24, %21
  %26 = mul i64 %25, 31
  %27 = load i8, ptr getelementptr inbounds nuw (i8, ptr @boxes, i64 72), align 8, !tbaa !17
  %28 = zext i8 %27 to i64
  %29 = add i64 %26, %28
  %30 = mul i64 %29, 31
  %31 = load i32, ptr getelementptr inbounds nuw (i8, ptr @boxes, i64 36), align 4, !tbaa !18
  %32 = sext i32 %31 to i64
  %33 = add i64 %30, %32
  %34 = mul i64 %33, 31
  %35 = load i8, ptr getelementptr inbounds nuw (i8, ptr @boxes, i64 2), align 2, !tbaa !18
  %36 = sext i8 %35 to i64
  %37 = add i64 %34, %36
  br label %87

38:                                               ; preds = %97
  %39 = mul i64 %99, 961
  %40 = add i64 %39, 2387
  %41 = tail call fastcc i32 @loops(i32 noundef 30) #4
  %42 = sext i32 %41 to i64
  %43 = add i64 %40, %42
  %44 = mul i64 %43, 31
  %45 = tail call fastcc i32 @loops(i32 noundef 0) #4
  %46 = sext i32 %45 to i64
  %47 = add i64 %44, %46
  %48 = mul i64 %47, 28629151
  %49 = load i32, ptr getelementptr inbounds nuw (i8, ptr @grid, i64 16), align 16, !tbaa !16
  %50 = sext i32 %49 to i64
  %51 = load i32, ptr getelementptr inbounds nuw (i8, ptr @grid, i64 20), align 4, !tbaa !16
  %52 = sext i32 %51 to i64
  %53 = load i32, ptr getelementptr inbounds nuw (i8, ptr @grid, i64 32), align 16, !tbaa !16
  %54 = sext i32 %53 to i64
  %55 = add nsw i64 %50, 6086099
  %56 = add nsw i64 %55, %52
  %57 = add i64 %56, %48
  %58 = add i64 %57, %54
  %59 = load i32, ptr @next.n, align 4, !tbaa !16
  %60 = mul i64 %58, 29791
  %61 = add nsw i32 %59, 2
  store i32 %61, ptr @next.n, align 4, !tbaa !16
  %62 = sext i32 %59 to i64
  %63 = add nsw i64 %62, -391513803275513544
  %64 = add i64 %63, %60
  %65 = mul i64 %64, 31
  %66 = zext i32 %22 to i64
  %67 = add i64 %65, %66
  %68 = mul i64 %67, 31
  %69 = sext i32 %0 to i64
  %70 = add i64 %68, %69
  %71 = mul i64 %70, 31
  %72 = load ptr, ptr %1, align 8, !tbaa !19
  %73 = load i8, ptr %72, align 1, !tbaa !18
  %74 = icmp ne i8 %73, 0
  %75 = zext i1 %74 to i64
  %76 = add i64 %71, %75
  tail call void @llvm.memcpy.p0.p0.i64(ptr noundef nonnull align 16 dereferenceable(40) @boxes, ptr noundef nonnull align 8 dereferenceable(40) getelementptr inbounds nuw (i8, ptr @boxes, i64 40), i64 40, i1 false), !tbaa.struct !22
  %77 = mul i64 %76, 31
  %78 = load i32, ptr getelementptr inbounds nuw (i8, ptr @boxes, i64 16), align 16, !tbaa !5
  %79 = sext i32 %78 to i64
  %80 = add i64 %77, %79
  %81 = lshr i64 %80, 17
  %82 = lshr i64 %80, 41
  %83 = xor i64 %82, %81
  %84 = xor i64 %83, %80
  %85 = urem i64 %84, 251
  %86 = trunc nuw nsw i64 %85 to i32
  ret i32 %86

87:                                               ; preds = %2, %97
  %88 = phi i32 [ -4, %2 ], [ %100, %97 ]
  %89 = phi i64 [ %37, %2 ], [ %99, %97 ]
  %90 = mul i64 %89, 31
  %91 = add i32 %88, 3
  %92 = icmp ult i32 %91, 10
  br i1 %92, label %93, label %97

93:                                               ; preds = %87
  %94 = zext nneg i32 %91 to i64
  %95 = getelementptr inbounds nuw [10 x i64], ptr @switch.table.main, i64 0, i64 %94
  %96 = load i64, ptr %95, align 8
  br label %97

97:                                               ; preds = %87, %93
  %98 = phi i64 [ %96, %93 ], [ -1, %87 ]
  %99 = add i64 %98, %90
  %100 = add nsw i32 %88, 1
  %101 = icmp eq i32 %100, 8
  br i1 %101, label %38, label %87, !llvm.loop !24
}

; Function Attrs: nofree norecurse nosync nounwind optsize memory(none) uwtable
define internal fastcc range(i32 -2147483644, -2147483648) i32 @loops(i32 noundef range(i32 0, 31) %0) unnamed_addr #1 {
  br label %2

2:                                                ; preds = %17, %1
  %3 = phi i32 [ %18, %17 ], [ 0, %1 ]
  %4 = phi i32 [ %12, %17 ], [ 0, %1 ]
  %5 = tail call i32 @llvm.smax.i32(i32 %4, i32 %0)
  br label %6

6:                                                ; preds = %2, %11
  %7 = phi i32 [ %12, %11 ], [ %4, %2 ]
  %8 = icmp eq i32 %7, %5
  br i1 %8, label %9, label %11

9:                                                ; preds = %15, %6
  %10 = phi i32 [ %5, %6 ], [ %12, %15 ]
  br label %19

11:                                               ; preds = %6
  %12 = add i32 %7, 1
  %13 = srem i32 %12, 3
  %14 = icmp eq i32 %13, 0
  br i1 %14, label %6, label %15, !llvm.loop !27

15:                                               ; preds = %11
  %16 = icmp sgt i32 %7, 16
  br i1 %16, label %9, label %17

17:                                               ; preds = %15
  %18 = add nsw i32 %12, %3
  br label %2, !llvm.loop !27

19:                                               ; preds = %9, %19
  %20 = phi i32 [ %23, %19 ], [ %3, %9 ]
  %21 = phi i32 [ %22, %19 ], [ %10, %9 ]
  %22 = add nsw i32 %21, -1
  %23 = xor i32 %21, %20
  %24 = icmp sgt i32 %21, 6
  %25 = icmp ne i32 %20, %21
  %26 = select i1 %24, i1 %25, i1 false
  br i1 %26, label %19, label %27, !llvm.loop !28

27:                                               ; preds = %19
  %28 = add i32 %23, 74
  ret i32 %28
}

; Function Attrs: mustprogress nocallback nofree nounwind willreturn memory(argmem: readwrite)
declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #2

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.smax.i32(i32, i32) #3

attributes #0 = { nofree norecurse nosync nounwind optsize memory(readwrite, argmem: read, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { nofree norecurse nosync nounwind optsize memory(none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #2 = { mustprogress nocallback nofree nounwind willreturn memory(argmem: readwrite) }
attributes #3 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
attributes #4 = { optsize }

!llvm.module.flags = !{!0, !1, !2, !3}
!llvm.ident = !{!4}

!0 = !{i32 1, !"wchar_size", i32 4}
!1 = !{i32 8, !"PIC Level", i32 2}
!2 = !{i32 7, !"PIE Level", i32 2}
!3 = !{i32 7, !"uwtable", i32 2}
!4 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!5 = !{!6, !10, i64 16}
!6 = !{!"box", !7, i64 0, !9, i64 8, !9, i64 16, !11, i64 24, !7, i64 32, !7, i64 36}
!7 = !{!"omnipotent char", !8, i64 0}
!8 = !{!"Simple C/C++ TBAA"}
!9 = !{!"", !10, i64 0, !10, i64 4}
!10 = !{!"int", !7, i64 0}
!11 = !{!"long long", !7, i64 0}
!12 = !{!6, !10, i64 8}
!13 = !{!6, !10, i64 20}
!14 = !{!6, !10, i64 12}
!15 = !{!6, !11, i64 24}
!16 = !{!10, !10, i64 0}
!17 = !{!6, !7, i64 32}
!18 = !{!7, !7, i64 0}
!19 = !{!20, !20, i64 0}
!20 = !{!"p1 omnipotent char", !21, i64 0}
!21 = !{!"any pointer", !7, i64 0}
!22 = !{i64 0, i64 8, !18, i64 8, i64 4, !16, i64 12, i64 4, !16, i64 16, i64 4, !16, i64 20, i64 4, !16, i64 24, i64 8, !23, i64 32, i64 1, !18, i64 36, i64 4, !18}
!23 = !{!11, !11, i64 0}
!24 = distinct !{!24, !25, !26}
!25 = !{!"llvm.loop.mustprogress"}
!26 = !{!"llvm.loop.unroll.disable"}
!27 = distinct !{!27, !25, !26}
!28 = distinct !{!28, !25, !26}
