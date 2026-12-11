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

; Function Attrs: nofree norecurse nosync nounwind memory(readwrite, argmem: read, inaccessiblemem: none) uwtable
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
  br label %107

38:                                               ; preds = %117, %52
  %39 = phi i32 [ %53, %52 ], [ 0, %117 ]
  %40 = phi i32 [ %47, %52 ], [ 0, %117 ]
  br label %41

41:                                               ; preds = %46, %38
  %42 = phi i32 [ %47, %46 ], [ %40, %38 ]
  %43 = icmp eq i32 %42, 30
  br i1 %43, label %44, label %46

44:                                               ; preds = %50, %41
  %45 = phi i32 [ 30, %41 ], [ %47, %50 ]
  br label %54

46:                                               ; preds = %41
  %47 = add i32 %42, 1
  %48 = srem i32 %47, 3
  %49 = icmp eq i32 %48, 0
  br i1 %49, label %41, label %50, !llvm.loop !19

50:                                               ; preds = %46
  %51 = icmp sgt i32 %42, 16
  br i1 %51, label %44, label %52

52:                                               ; preds = %50
  %53 = add nsw i32 %47, %39
  br label %38, !llvm.loop !19

54:                                               ; preds = %44, %54
  %55 = phi i32 [ %58, %54 ], [ %39, %44 ]
  %56 = phi i32 [ %57, %54 ], [ %45, %44 ]
  %57 = add nsw i32 %56, -1
  %58 = xor i32 %56, %55
  %59 = icmp sgt i32 %56, 6
  %60 = icmp ne i32 %55, %56
  %61 = select i1 %59, i1 %60, i1 false
  br i1 %61, label %54, label %62, !llvm.loop !22

62:                                               ; preds = %54
  %63 = mul i64 %119, 961
  %64 = add i64 %63, 2387
  %65 = add i32 %58, 74
  %66 = sext i32 %65 to i64
  %67 = add i64 %64, %66
  %68 = mul i64 %67, 887503681
  %69 = load i32, ptr getelementptr inbounds nuw (i8, ptr @grid, i64 16), align 16, !tbaa !16
  %70 = sext i32 %69 to i64
  %71 = load i32, ptr getelementptr inbounds nuw (i8, ptr @grid, i64 20), align 4, !tbaa !16
  %72 = sext i32 %71 to i64
  %73 = load i32, ptr getelementptr inbounds nuw (i8, ptr @grid, i64 32), align 16, !tbaa !16
  %74 = sext i32 %73 to i64
  %75 = add i64 %68, 2124643273
  %76 = add i64 %75, %70
  %77 = add i64 %76, %72
  %78 = add i64 %77, %74
  %79 = load i32, ptr @next.n, align 4, !tbaa !16
  %80 = mul i64 %78, 29791
  %81 = add i64 %80, -391513803275513546
  %82 = add nsw i32 %79, 2
  store i32 %82, ptr @next.n, align 4, !tbaa !16
  %83 = sext i32 %82 to i64
  %84 = add i64 %81, %83
  %85 = mul i64 %84, 31
  %86 = zext i32 %22 to i64
  %87 = add i64 %85, %86
  %88 = mul i64 %87, 31
  %89 = sext i32 %0 to i64
  %90 = add i64 %88, %89
  %91 = mul i64 %90, 31
  %92 = load ptr, ptr %1, align 8, !tbaa !23
  %93 = load i8, ptr %92, align 1, !tbaa !18
  %94 = icmp ne i8 %93, 0
  %95 = zext i1 %94 to i64
  %96 = add i64 %91, %95
  tail call void @llvm.memcpy.p0.p0.i64(ptr noundef nonnull align 16 dereferenceable(40) @boxes, ptr noundef nonnull align 8 dereferenceable(40) getelementptr inbounds nuw (i8, ptr @boxes, i64 40), i64 40, i1 false), !tbaa.struct !26
  %97 = mul i64 %96, 31
  %98 = load i32, ptr getelementptr inbounds nuw (i8, ptr @boxes, i64 16), align 16, !tbaa !5
  %99 = sext i32 %98 to i64
  %100 = add i64 %97, %99
  %101 = lshr i64 %100, 17
  %102 = lshr i64 %100, 41
  %103 = xor i64 %102, %101
  %104 = xor i64 %103, %100
  %105 = urem i64 %104, 251
  %106 = trunc nuw nsw i64 %105 to i32
  ret i32 %106

107:                                              ; preds = %2, %117
  %108 = phi i32 [ -4, %2 ], [ %120, %117 ]
  %109 = phi i64 [ %37, %2 ], [ %119, %117 ]
  %110 = mul i64 %109, 31
  %111 = add i32 %108, 3
  %112 = icmp ult i32 %111, 10
  br i1 %112, label %113, label %117

113:                                              ; preds = %107
  %114 = zext nneg i32 %111 to i64
  %115 = getelementptr inbounds nuw [10 x i64], ptr @switch.table.main, i64 0, i64 %114
  %116 = load i64, ptr %115, align 8
  br label %117

117:                                              ; preds = %107, %113
  %118 = phi i64 [ %116, %113 ], [ -1, %107 ]
  %119 = add i64 %118, %110
  %120 = add nsw i32 %108, 1
  %121 = icmp eq i32 %120, 8
  br i1 %121, label %38, label %107, !llvm.loop !28
}

; Function Attrs: mustprogress nocallback nofree nounwind willreturn memory(argmem: readwrite)
declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1

attributes #0 = { nofree norecurse nosync nounwind memory(readwrite, argmem: read, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress nocallback nofree nounwind willreturn memory(argmem: readwrite) }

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
!19 = distinct !{!19, !20, !21}
!20 = !{!"llvm.loop.mustprogress"}
!21 = !{!"llvm.loop.unroll.disable"}
!22 = distinct !{!22, !20, !21}
!23 = !{!24, !24, i64 0}
!24 = !{!"p1 omnipotent char", !25, i64 0}
!25 = !{!"any pointer", !7, i64 0}
!26 = !{i64 0, i64 8, !18, i64 8, i64 4, !16, i64 12, i64 4, !16, i64 16, i64 4, !16, i64 20, i64 4, !16, i64 24, i64 8, !27, i64 32, i64 1, !18, i64 36, i64 4, !18}
!27 = !{!11, !11, i64 0}
!28 = distinct !{!28, !20, !21}
