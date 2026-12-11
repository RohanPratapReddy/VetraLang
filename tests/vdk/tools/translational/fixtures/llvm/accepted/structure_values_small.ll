; ModuleID = 'structure_values.c'
source_filename = "structure_values.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

%struct.big = type { [9 x i32], %struct.pair }
%struct.pair = type { i64, i64 }

@global_pair.0 = internal unnamed_addr global i1 false, align 8

; Function Attrs: nofree norecurse nosync nounwind optsize memory(readwrite, argmem: none, inaccessiblemem: none) uwtable
define dso_local range(i32 0, 251) i32 @main() local_unnamed_addr #0 {
  %1 = alloca %struct.big, align 8
  %2 = alloca %struct.big, align 8
  %3 = alloca [4 x i32], align 4
  call void @llvm.lifetime.start.p0(i64 56, ptr nonnull %2) #4
  call void @llvm.memset.p0.i64(ptr noundef nonnull align 8 dereferenceable(56) %2, i8 0, i64 40, i1 false), !alias.scope !5
  br label %4

4:                                                ; preds = %4, %0
  %5 = phi i64 [ 0, %0 ], [ %9, %4 ]
  %6 = getelementptr inbounds nuw [9 x i32], ptr %2, i64 0, i64 %5
  %7 = trunc i64 %5 to i32
  %8 = mul i32 %7, 3
  store i32 %8, ptr %6, align 4, !tbaa !8, !alias.scope !5
  %9 = add nuw nsw i64 %5, 1
  %10 = icmp eq i64 %9, 9
  br i1 %10, label %11, label %4, !llvm.loop !12

11:                                               ; preds = %4
  %12 = getelementptr inbounds nuw i8, ptr %2, i64 40
  store i64 3, ptr %12, align 8, !tbaa !15, !alias.scope !5
  %13 = getelementptr inbounds nuw i8, ptr %2, i64 48
  store i64 -3, ptr %13, align 8, !tbaa !15, !alias.scope !5
  call void @llvm.lifetime.start.p0(i64 56, ptr nonnull %1)
  call void @llvm.memcpy.p0.p0.i64(ptr noundef nonnull align 8 dereferenceable(56) %1, ptr noundef nonnull align 8 dereferenceable(56) %2, i64 56, i1 false)
  %14 = getelementptr inbounds nuw i8, ptr %1, i64 40
  %15 = load i64, ptr %14, align 8, !tbaa !17
  %16 = add nsw i64 %15, -35
  br label %17

17:                                               ; preds = %17, %11
  %18 = phi i64 [ 0, %11 ], [ %24, %17 ]
  %19 = phi i64 [ %16, %11 ], [ %23, %17 ]
  %20 = getelementptr inbounds nuw [9 x i32], ptr %1, i64 0, i64 %18
  %21 = load i32, ptr %20, align 4, !tbaa !8
  %22 = sext i32 %21 to i64
  %23 = add nsw i64 %19, %22
  store i32 0, ptr %20, align 4, !tbaa !8
  %24 = add nuw nsw i64 %18, 1
  %25 = icmp eq i64 %24, 9
  br i1 %25, label %26, label %17, !llvm.loop !20

26:                                               ; preds = %17
  call void @llvm.lifetime.end.p0(i64 56, ptr nonnull %1)
  %27 = getelementptr inbounds nuw i8, ptr %2, i64 32
  %28 = load i32, ptr %27, align 8, !tbaa !8
  %29 = sext i32 %28 to i64
  %30 = add nsw i64 %23, %29
  %31 = mul i64 %30, 25
  %32 = add i64 %31, 134
  %33 = and i64 %31, 1
  %34 = icmp eq i64 %33, 0
  %35 = load i1, ptr @global_pair.0, align 8
  %36 = select i1 %35, i64 95, i64 -1
  %37 = select i1 %34, i64 %36, i64 -100
  %38 = add nsw i64 %32, %37
  store i1 true, ptr @global_pair.0, align 8
  %39 = mul nsw i64 %38, 3
  %40 = select i1 %35, i64 13024, i64 3424
  %41 = add i64 %40, %39
  %42 = and i64 %39, 15
  store i32 1, ptr %3, align 4, !tbaa !8
  %43 = getelementptr inbounds nuw i8, ptr %3, i64 4
  store i32 2, ptr %43, align 4, !tbaa !8
  %44 = getelementptr inbounds nuw i8, ptr %3, i64 8
  store i32 3, ptr %44, align 4, !tbaa !8
  %45 = getelementptr inbounds nuw i8, ptr %3, i64 12
  store i32 4, ptr %45, align 4, !tbaa !8
  %46 = and i64 %39, 3
  %47 = getelementptr inbounds nuw [4 x i32], ptr %3, i64 0, i64 %46
  %48 = load i32, ptr %47, align 4, !tbaa !8
  %49 = sext i32 %48 to i64
  %50 = add i64 %41, %49
  %51 = add i64 %50, %42
  %52 = freeze i64 %51
  %53 = add i64 %52, 49
  %54 = srem i64 %53, 251
  %55 = add nsw i64 %54, 251
  %56 = icmp slt i64 %54, 0
  %57 = select i1 %56, i64 %55, i64 %54
  %58 = trunc nuw nsw i64 %57 to i32
  call void @llvm.lifetime.end.p0(i64 56, ptr nonnull %2) #4
  ret i32 %58
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: mustprogress nocallback nofree nounwind willreturn memory(argmem: write)
declare void @llvm.memset.p0.i64(ptr writeonly captures(none), i8, i64, i1 immarg) #2

; Function Attrs: nocallback nofree nounwind willreturn memory(argmem: readwrite)
declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #3

attributes #0 = { nofree norecurse nosync nounwind optsize memory(readwrite, argmem: none, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #2 = { mustprogress nocallback nofree nounwind willreturn memory(argmem: write) }
attributes #3 = { nocallback nofree nounwind willreturn memory(argmem: readwrite) }
attributes #4 = { nounwind }

!llvm.module.flags = !{!0, !1, !2, !3}
!llvm.ident = !{!4}

!0 = !{i32 1, !"wchar_size", i32 4}
!1 = !{i32 8, !"PIC Level", i32 2}
!2 = !{i32 7, !"PIE Level", i32 2}
!3 = !{i32 7, !"uwtable", i32 2}
!4 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!5 = !{!6}
!6 = distinct !{!6, !7, !"grow: argument 0"}
!7 = distinct !{!7, !"grow"}
!8 = !{!9, !9, i64 0}
!9 = !{!"int", !10, i64 0}
!10 = !{!"omnipotent char", !11, i64 0}
!11 = !{!"Simple C/C++ TBAA"}
!12 = distinct !{!12, !13, !14}
!13 = !{!"llvm.loop.mustprogress"}
!14 = !{!"llvm.loop.unroll.disable"}
!15 = !{!16, !16, i64 0}
!16 = !{!"long", !10, i64 0}
!17 = !{!18, !16, i64 40}
!18 = !{!"big", !10, i64 0, !19, i64 40}
!19 = !{!"pair", !16, i64 0, !16, i64 8}
!20 = distinct !{!20, !13, !14}
