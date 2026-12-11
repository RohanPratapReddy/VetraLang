; ModuleID = 'memory_builtins.c'
source_filename = "memory_builtins.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

@current = dso_local local_unnamed_addr global i32 6, align 4

; Function Attrs: nofree norecurse nosync nounwind optsize memory(read, argmem: none, inaccessiblemem: none) uwtable
define dso_local range(i32 0, 251) i32 @main() local_unnamed_addr #0 {
  %1 = alloca [64 x i8], align 16
  %2 = alloca [64 x i8], align 16
  call void @llvm.lifetime.start.p0(i64 64, ptr nonnull %1) #4
  call void @llvm.lifetime.start.p0(i64 64, ptr nonnull %2) #4
  br label %81

3:                                                ; preds = %81
  call void @llvm.memset.p0.i64(ptr noundef nonnull align 16 dereferenceable(64) %2, i8 -85, i64 64, i1 false)
  %4 = getelementptr inbounds nuw i8, ptr %2, i64 3
  call void @llvm.memcpy.p0.p0.i64(ptr noundef nonnull align 1 dereferenceable(40) %4, ptr noundef nonnull align 16 dereferenceable(40) %1, i64 40, i1 false)
  br label %5

5:                                                ; preds = %5, %3
  %6 = phi i64 [ 0, %3 ], [ %13, %5 ]
  %7 = phi i32 [ -2128831035, %3 ], [ %12, %5 ]
  %8 = getelementptr inbounds nuw i8, ptr %2, i64 %6
  %9 = load i8, ptr %8, align 1, !tbaa !5
  %10 = zext i8 %9 to i32
  %11 = xor i32 %7, %10
  %12 = mul i32 %11, 16777619
  %13 = add nuw nsw i64 %6, 1
  %14 = icmp eq i64 %13, 64
  br i1 %14, label %15, label %5, !llvm.loop !8

15:                                               ; preds = %5
  %16 = getelementptr inbounds nuw i8, ptr %1, i64 5
  call void @llvm.memmove.p0.p0.i64(ptr noundef nonnull align 1 dereferenceable(30) %16, ptr noundef nonnull align 16 dereferenceable(30) %1, i64 30, i1 false)
  br label %17

17:                                               ; preds = %17, %15
  %18 = phi i64 [ 0, %15 ], [ %25, %17 ]
  %19 = phi i32 [ -2128831035, %15 ], [ %24, %17 ]
  %20 = getelementptr inbounds nuw i8, ptr %1, i64 %18
  %21 = load i8, ptr %20, align 1, !tbaa !5
  %22 = zext i8 %21 to i32
  %23 = xor i32 %19, %22
  %24 = mul i32 %23, 16777619
  %25 = add nuw nsw i64 %18, 1
  %26 = icmp eq i64 %25, 64
  br i1 %26, label %27, label %17, !llvm.loop !8

27:                                               ; preds = %17
  %28 = getelementptr inbounds nuw i8, ptr %1, i64 9
  call void @llvm.memmove.p0.p0.i64(ptr noundef nonnull align 16 dereferenceable(40) %1, ptr noundef nonnull align 1 dereferenceable(40) %28, i64 40, i1 false)
  br label %29

29:                                               ; preds = %29, %27
  %30 = phi i64 [ 0, %27 ], [ %37, %29 ]
  %31 = phi i32 [ -2128831035, %27 ], [ %36, %29 ]
  %32 = getelementptr inbounds nuw i8, ptr %1, i64 %30
  %33 = load i8, ptr %32, align 1, !tbaa !5
  %34 = zext i8 %33 to i32
  %35 = xor i32 %31, %34
  %36 = mul i32 %35, 16777619
  %37 = add nuw nsw i64 %30, 1
  %38 = icmp eq i64 %37, 64
  br i1 %38, label %39, label %29, !llvm.loop !8

39:                                               ; preds = %29
  %40 = xor i32 %24, %12
  %41 = mul i32 %40, 31
  %42 = add i32 %36, %41
  %43 = urem i32 %42, 17
  %44 = zext nneg i32 %43 to i64
  %45 = getelementptr inbounds nuw i8, ptr %1, i64 %44
  call void @llvm.memcpy.p0.p0.i64(ptr nonnull align 16 %2, ptr nonnull align 1 %45, i64 %44, i1 false)
  %46 = trunc nuw nsw i32 %43 to i8
  call void @llvm.memset.p0.i64(ptr nonnull align 16 %1, i8 %46, i64 %44, i1 false)
  br label %47

47:                                               ; preds = %47, %39
  %48 = phi i64 [ 0, %39 ], [ %55, %47 ]
  %49 = phi i32 [ -2128831035, %39 ], [ %54, %47 ]
  %50 = getelementptr inbounds nuw i8, ptr %2, i64 %48
  %51 = load i8, ptr %50, align 1, !tbaa !5
  %52 = zext i8 %51 to i32
  %53 = xor i32 %49, %52
  %54 = mul i32 %53, 16777619
  %55 = add nuw nsw i64 %48, 1
  %56 = icmp eq i64 %55, 64
  br i1 %56, label %57, label %47, !llvm.loop !8

57:                                               ; preds = %47, %57
  %58 = phi i64 [ %65, %57 ], [ 0, %47 ]
  %59 = phi i32 [ %64, %57 ], [ -2128831035, %47 ]
  %60 = getelementptr inbounds nuw i8, ptr %1, i64 %58
  %61 = load i8, ptr %60, align 1, !tbaa !5
  %62 = zext i8 %61 to i32
  %63 = xor i32 %59, %62
  %64 = mul i32 %63, 16777619
  %65 = add nuw nsw i64 %58, 1
  %66 = icmp eq i64 %65, 64
  br i1 %66, label %67, label %57, !llvm.loop !8

67:                                               ; preds = %57
  %68 = mul i32 %42, 31
  %69 = load i32, ptr @current, align 4, !tbaa !11
  %70 = mul i32 %69, 10
  %71 = add i32 %68, 2120
  %72 = add i32 %71, %54
  %73 = add i32 %72, %64
  %74 = add i32 %73, %70
  %75 = icmp eq i32 %69, 6
  %76 = select i1 %75, i32 2, i32 3
  %77 = icmp eq i32 %69, 0
  %78 = select i1 %77, i32 1, i32 %76
  %79 = add i32 %74, %78
  %80 = urem i32 %79, 251
  call void @llvm.lifetime.end.p0(i64 64, ptr nonnull %2) #4
  call void @llvm.lifetime.end.p0(i64 64, ptr nonnull %1) #4
  ret i32 %80

81:                                               ; preds = %0, %81
  %82 = phi i64 [ 0, %0 ], [ %86, %81 ]
  %83 = trunc i64 %82 to i8
  %84 = mul i8 %83, 7
  %85 = getelementptr inbounds nuw [64 x i8], ptr %1, i64 0, i64 %82
  store i8 %84, ptr %85, align 1, !tbaa !5
  %86 = add nuw nsw i64 %82, 1
  %87 = icmp eq i64 %86, 64
  br i1 %87, label %3, label %81, !llvm.loop !13
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: mustprogress nocallback nofree nounwind willreturn memory(argmem: write)
declare void @llvm.memset.p0.i64(ptr writeonly captures(none), i8, i64, i1 immarg) #2

; Function Attrs: mustprogress nocallback nofree nounwind willreturn memory(argmem: readwrite)
declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #3

; Function Attrs: mustprogress nocallback nofree nounwind willreturn memory(argmem: readwrite)
declare void @llvm.memmove.p0.p0.i64(ptr writeonly captures(none), ptr readonly captures(none), i64, i1 immarg) #3

attributes #0 = { nofree norecurse nosync nounwind optsize memory(read, argmem: none, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #2 = { mustprogress nocallback nofree nounwind willreturn memory(argmem: write) }
attributes #3 = { mustprogress nocallback nofree nounwind willreturn memory(argmem: readwrite) }
attributes #4 = { nounwind }

!llvm.module.flags = !{!0, !1, !2, !3}
!llvm.ident = !{!4}

!0 = !{i32 1, !"wchar_size", i32 4}
!1 = !{i32 8, !"PIC Level", i32 2}
!2 = !{i32 7, !"PIE Level", i32 2}
!3 = !{i32 7, !"uwtable", i32 2}
!4 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!5 = !{!6, !6, i64 0}
!6 = !{!"omnipotent char", !7, i64 0}
!7 = !{!"Simple C/C++ TBAA"}
!8 = distinct !{!8, !9, !10}
!9 = !{!"llvm.loop.mustprogress"}
!10 = !{!"llvm.loop.unroll.disable"}
!11 = !{!12, !12, i64 0}
!12 = !{!"int", !6, i64 0}
!13 = distinct !{!13, !9, !10}
