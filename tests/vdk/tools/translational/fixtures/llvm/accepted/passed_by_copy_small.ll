; ModuleID = 'passed_by_copy.c'
source_filename = "passed_by_copy.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

%struct.big = type { i64, i64, i64, [8 x i32] }

@sizes = dso_local local_unnamed_addr global [6 x i64] [i64 0, i64 1, i64 13, i64 255, i64 700, i64 1900], align 16
@pick = dso_local local_unnamed_addr global ptr @change, align 8
@room = internal unnamed_addr global [4096 x i8] zeroinitializer, align 16

; Function Attrs: mustprogress nofree noinline norecurse nosync nounwind optsize willreturn memory(argmem: read) uwtable
define dso_local i64 @change(ptr noundef readonly byval(%struct.big) align 8 captures(none) %0, i32 noundef %1) #0 {
  %3 = sext i32 %1 to i64
  %4 = load i64, ptr %0, align 8, !tbaa !5
  %5 = add nsw i64 %4, %3
  %6 = getelementptr inbounds nuw i8, ptr %0, i64 24
  %7 = and i32 %1, 7
  %8 = zext nneg i32 %7 to i64
  %9 = getelementptr inbounds nuw [8 x i32], ptr %6, i64 0, i64 %8
  %10 = load i32, ptr %9, align 4, !tbaa !10
  %11 = add nsw i32 %10, 3
  %12 = sext i32 %11 to i64
  %13 = add nsw i64 %5, %12
  %14 = getelementptr inbounds nuw i8, ptr %0, i64 16
  %15 = load i64, ptr %14, align 8, !tbaa !12
  %16 = add nsw i64 %13, %15
  ret i64 %16
}

; Function Attrs: mustprogress nofree noinline norecurse nosync nounwind optsize willreturn memory(argmem: read) uwtable
define dso_local i64 @both(ptr noundef readonly byval(%struct.big) align 8 captures(none) %0, ptr noundef readonly byval(%struct.big) align 8 captures(none) %1) local_unnamed_addr #0 {
  %3 = getelementptr inbounds nuw i8, ptr %1, i64 8
  %4 = load i64, ptr %3, align 8, !tbaa !13
  %5 = getelementptr inbounds nuw i8, ptr %0, i64 8
  %6 = load i64, ptr %5, align 8, !tbaa !13
  %7 = add nsw i64 %6, %4
  %8 = add nsw i64 %7, %4
  %9 = mul nsw i64 %7, 7
  %10 = add nsw i64 %9, %8
  ret i64 %10
}

; Function Attrs: nounwind optsize uwtable
define dso_local range(i32 0, 251) i32 @main() local_unnamed_addr #1 {
  %1 = alloca %struct.big, align 8
  call void @llvm.lifetime.start.p0(i64 56, ptr nonnull %1) #6
  %2 = getelementptr inbounds nuw i8, ptr %1, i64 32
  call void @llvm.memset.p0.i64(ptr noundef nonnull align 8 dereferenceable(24) %2, i8 0, i64 24, i1 false)
  store i64 1, ptr %1, align 8
  %3 = getelementptr inbounds nuw i8, ptr %1, i64 8
  store i64 2, ptr %3, align 8
  %4 = getelementptr inbounds nuw i8, ptr %1, i64 16
  store i64 3, ptr %4, align 8
  %5 = getelementptr inbounds nuw i8, ptr %1, i64 24
  store i32 4, ptr %5, align 8
  %6 = getelementptr inbounds nuw i8, ptr %1, i64 28
  store i32 5, ptr %6, align 4
  %7 = getelementptr inbounds nuw i8, ptr %1, i64 32
  store i32 6, ptr %7, align 8
  br label %17

8:                                                ; preds = %17
  %9 = mul i64 %29, 31
  %10 = load ptr, ptr @pick, align 8, !tbaa !14
  %11 = tail call i64 %10(ptr noundef nonnull byval(%struct.big) align 8 %1, i32 noundef 2) #7
  %12 = add i64 %11, %9
  %13 = mul i64 %12, 31
  %14 = tail call i64 @both(ptr noundef nonnull byval(%struct.big) align 8 %1, ptr noundef nonnull byval(%struct.big) align 8 %1) #8
  %15 = add i64 %14, 33
  %16 = add i64 %15, %13
  br label %46

17:                                               ; preds = %0, %17
  %18 = phi i32 [ 0, %0 ], [ %30, %17 ]
  %19 = phi i64 [ -3750763034362895579, %0 ], [ %29, %17 ]
  %20 = mul i64 %19, 31
  %21 = tail call i64 @change(ptr noundef nonnull byval(%struct.big) align 8 %1, i32 noundef %18) #8
  %22 = and i32 %18, 7
  %23 = zext nneg i32 %22 to i64
  %24 = getelementptr inbounds nuw [8 x i32], ptr %5, i64 0, i64 %23
  %25 = load i32, ptr %24, align 4, !tbaa !10
  %26 = sext i32 %25 to i64
  %27 = add i64 %20, 1
  %28 = add i64 %27, %21
  %29 = add i64 %28, %26
  %30 = add nuw nsw i32 %18, 1
  %31 = icmp eq i32 %30, 9
  br i1 %31, label %8, label %17, !llvm.loop !16

32:                                               ; preds = %46
  tail call void @llvm.memset.p0.i64(ptr noundef nonnull align 16 dereferenceable(700) @room, i8 90, i64 700, i1 false)
  br label %33

33:                                               ; preds = %33, %32
  %34 = phi i64 [ 0, %32 ], [ %41, %33 ]
  %35 = phi i64 [ %54, %32 ], [ %40, %33 ]
  %36 = getelementptr inbounds nuw [4096 x i8], ptr @room, i64 0, i64 %34
  %37 = load i8, ptr %36, align 1, !tbaa !19
  %38 = zext i8 %37 to i64
  %39 = xor i64 %35, %38
  %40 = mul i64 %39, 1099511628211
  %41 = add nuw nsw i64 %34, 1
  %42 = icmp eq i64 %41, 4096
  br i1 %42, label %43, label %33, !llvm.loop !20

43:                                               ; preds = %33
  %44 = urem i64 %40, 251
  %45 = trunc nuw nsw i64 %44 to i32
  call void @llvm.lifetime.end.p0(i64 56, ptr nonnull %1) #6
  ret i32 %45

46:                                               ; preds = %8, %46
  %47 = phi i64 [ 0, %8 ], [ %55, %46 ]
  %48 = phi i64 [ %16, %8 ], [ %54, %46 ]
  %49 = getelementptr inbounds nuw [6 x i64], ptr @sizes, i64 0, i64 %47
  %50 = load i64, ptr %49, align 8, !tbaa !21
  %51 = trunc i64 %47 to i32
  %52 = mul i32 %51, 17
  %53 = add i32 %52, 3
  %54 = tail call fastcc i64 @blocks(i64 noundef %48, i64 noundef %50, i32 noundef %53) #8
  %55 = add nuw nsw i64 %47, 1
  %56 = icmp eq i64 %55, 6
  br i1 %56, label %32, label %46, !llvm.loop !22
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #2

; Function Attrs: mustprogress nocallback nofree nounwind willreturn memory(argmem: write)
declare void @llvm.memset.p0.i64(ptr writeonly captures(none), i8, i64, i1 immarg) #3

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr captures(none)) #2

; Function Attrs: nofree noinline norecurse nosync nounwind optsize memory(readwrite, argmem: none, inaccessiblemem: none) uwtable
define internal fastcc i64 @blocks(i64 noundef %0, i64 noundef %1, i32 noundef range(i32 -2147483645, 89) %2) unnamed_addr #4 {
  %4 = trunc i32 %2 to i8
  tail call void @llvm.memset.p0.i64(ptr nonnull align 16 @room, i8 %4, i64 %1, i1 false)
  %5 = icmp eq i64 %1, 0
  br i1 %5, label %8, label %6

6:                                                ; preds = %3
  %7 = zext i32 %2 to i64
  br label %54

8:                                                ; preds = %54, %3
  tail call void @llvm.memmove.p0.p0.i64(ptr nonnull align 1 getelementptr inbounds nuw (i8, ptr @room, i64 7), ptr nonnull align 16 @room, i64 %1, i1 false)
  br label %9

9:                                                ; preds = %9, %8
  %10 = phi i64 [ 0, %8 ], [ %17, %9 ]
  %11 = phi i64 [ %0, %8 ], [ %16, %9 ]
  %12 = getelementptr inbounds nuw [4096 x i8], ptr @room, i64 0, i64 %10
  %13 = load i8, ptr %12, align 1, !tbaa !19
  %14 = zext i8 %13 to i64
  %15 = xor i64 %11, %14
  %16 = mul i64 %15, 1099511628211
  %17 = add nuw nsw i64 %10, 1
  %18 = icmp eq i64 %17, 4096
  br i1 %18, label %19, label %9, !llvm.loop !20

19:                                               ; preds = %9
  tail call void @llvm.memmove.p0.p0.i64(ptr nonnull align 16 @room, ptr nonnull align 1 getelementptr inbounds nuw (i8, ptr @room, i64 13), i64 %1, i1 false)
  br label %20

20:                                               ; preds = %20, %19
  %21 = phi i64 [ 0, %19 ], [ %28, %20 ]
  %22 = phi i64 [ %16, %19 ], [ %27, %20 ]
  %23 = getelementptr inbounds nuw [4096 x i8], ptr @room, i64 0, i64 %21
  %24 = load i8, ptr %23, align 1, !tbaa !19
  %25 = zext i8 %24 to i64
  %26 = xor i64 %22, %25
  %27 = mul i64 %26, 1099511628211
  %28 = add nuw nsw i64 %21, 1
  %29 = icmp eq i64 %28, 4096
  br i1 %29, label %30, label %20, !llvm.loop !20

30:                                               ; preds = %20
  tail call void @llvm.memcpy.p0.p0.i64(ptr nonnull align 16 getelementptr inbounds nuw (i8, ptr @room, i64 2048), ptr nonnull align 16 @room, i64 %1, i1 false)
  br label %31

31:                                               ; preds = %31, %30
  %32 = phi i64 [ 0, %30 ], [ %39, %31 ]
  %33 = phi i64 [ %27, %30 ], [ %38, %31 ]
  %34 = getelementptr inbounds nuw [4096 x i8], ptr @room, i64 0, i64 %32
  %35 = load i8, ptr %34, align 1, !tbaa !19
  %36 = zext i8 %35 to i64
  %37 = xor i64 %33, %36
  %38 = mul i64 %37, 1099511628211
  %39 = add nuw nsw i64 %32, 1
  %40 = icmp eq i64 %39, 4096
  br i1 %40, label %41, label %31, !llvm.loop !20

41:                                               ; preds = %31
  %42 = add i8 %4, 1
  tail call void @llvm.memset.p0.i64(ptr nonnull align 1 getelementptr inbounds nuw (i8, ptr @room, i64 1), i8 %42, i64 %1, i1 false)
  br label %43

43:                                               ; preds = %43, %41
  %44 = phi i64 [ 0, %41 ], [ %51, %43 ]
  %45 = phi i64 [ %38, %41 ], [ %50, %43 ]
  %46 = getelementptr inbounds nuw [4096 x i8], ptr @room, i64 0, i64 %44
  %47 = load i8, ptr %46, align 1, !tbaa !19
  %48 = zext i8 %47 to i64
  %49 = xor i64 %45, %48
  %50 = mul i64 %49, 1099511628211
  %51 = add nuw nsw i64 %44, 1
  %52 = icmp eq i64 %51, 4096
  br i1 %52, label %53, label %43, !llvm.loop !20

53:                                               ; preds = %43
  ret i64 %50

54:                                               ; preds = %6, %54
  %55 = phi i64 [ 0, %6 ], [ %60, %54 ]
  %56 = mul i64 %55, 7
  %57 = add i64 %56, %7
  %58 = trunc i64 %57 to i8
  %59 = getelementptr inbounds nuw [4096 x i8], ptr @room, i64 0, i64 %55
  store i8 %58, ptr %59, align 1, !tbaa !19
  %60 = add nuw i64 %55, 1
  %61 = icmp eq i64 %60, %1
  br i1 %61, label %8, label %54, !llvm.loop !23
}

; Function Attrs: mustprogress nocallback nofree nounwind willreturn memory(argmem: readwrite)
declare void @llvm.memmove.p0.p0.i64(ptr writeonly captures(none), ptr readonly captures(none), i64, i1 immarg) #5

; Function Attrs: mustprogress nocallback nofree nounwind willreturn memory(argmem: readwrite)
declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #5

attributes #0 = { mustprogress nofree noinline norecurse nosync nounwind optsize willreturn memory(argmem: read) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { nounwind optsize uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #2 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #3 = { mustprogress nocallback nofree nounwind willreturn memory(argmem: write) }
attributes #4 = { nofree noinline norecurse nosync nounwind optsize memory(readwrite, argmem: none, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #5 = { mustprogress nocallback nofree nounwind willreturn memory(argmem: readwrite) }
attributes #6 = { nounwind }
attributes #7 = { nounwind optsize }
attributes #8 = { optsize }

!llvm.module.flags = !{!0, !1, !2, !3}
!llvm.ident = !{!4}

!0 = !{i32 1, !"wchar_size", i32 4}
!1 = !{i32 8, !"PIC Level", i32 2}
!2 = !{i32 7, !"PIE Level", i32 2}
!3 = !{i32 7, !"uwtable", i32 2}
!4 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!5 = !{!6, !7, i64 0}
!6 = !{!"big", !7, i64 0, !7, i64 8, !7, i64 16, !8, i64 24}
!7 = !{!"long", !8, i64 0}
!8 = !{!"omnipotent char", !9, i64 0}
!9 = !{!"Simple C/C++ TBAA"}
!10 = !{!11, !11, i64 0}
!11 = !{!"int", !8, i64 0}
!12 = !{!6, !7, i64 16}
!13 = !{!6, !7, i64 8}
!14 = !{!15, !15, i64 0}
!15 = !{!"any pointer", !8, i64 0}
!16 = distinct !{!16, !17, !18}
!17 = !{!"llvm.loop.mustprogress"}
!18 = !{!"llvm.loop.unroll.disable"}
!19 = !{!8, !8, i64 0}
!20 = distinct !{!20, !17, !18}
!21 = !{!7, !7, i64 0}
!22 = distinct !{!22, !17, !18}
!23 = distinct !{!23, !17, !18}
