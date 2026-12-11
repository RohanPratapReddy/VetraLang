; ModuleID = 'aggregates_and_floats.c'
source_filename = "aggregates_and_floats.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

%struct.node = type { i8, i32, [3 x i16], double, float }

@bytes = dso_local local_unnamed_addr global <{ i8, i8, i8, i8, i8, [11 x i8] }> <{ i8 -1, i8 1, i8 2, i8 -128, i8 4, [11 x i8] zeroinitializer }>, align 16
@nodes = internal global [3 x { i8, [3 x i8], i32, [3 x i16], [2 x i8], double, float, [4 x i8] }] [{ i8, [3 x i8], i32, [3 x i16], [2 x i8], double, float, [4 x i8] } { i8 1, [3 x i8] zeroinitializer, i32 100, [3 x i16] [i16 1, i16 2, i16 3], [2 x i8] zeroinitializer, double 1.500000e+00, float 2.500000e-01, [4 x i8] zeroinitializer }, { i8, [3 x i8], i32, [3 x i16], [2 x i8], double, float, [4 x i8] } { i8 -2, [3 x i8] zeroinitializer, i32 -200, [3 x i16] [i16 -1, i16 5, i16 6], [2 x i8] zeroinitializer, double -2.250000e+00, float 3.000000e+00, [4 x i8] zeroinitializer }, { i8, [3 x i8], i32, [3 x i16], [2 x i8], double, float, [4 x i8] } { i8 3, [3 x i8] zeroinitializer, i32 300, [3 x i16] [i16 7, i16 8, i16 9], [2 x i8] zeroinitializer, double 1.000000e+10, float 0xBFB99999A0000000, [4 x i8] zeroinitializer }], align 16

; Function Attrs: nofree noinline norecurse nosync nounwind optsize memory(argmem: read) uwtable
define dso_local i32 @walk(ptr noundef readonly captures(none) %0, i32 noundef %1) local_unnamed_addr #0 {
  %3 = icmp sgt i32 %1, 0
  br i1 %3, label %4, label %6

4:                                                ; preds = %2
  %5 = zext nneg i32 %1 to i64
  br label %8

6:                                                ; preds = %8, %2
  %7 = phi i32 [ 0, %2 ], [ %35, %8 ]
  ret i32 %7

8:                                                ; preds = %4, %8
  %9 = phi i64 [ 0, %4 ], [ %36, %8 ]
  %10 = phi i32 [ 0, %4 ], [ %35, %8 ]
  %11 = getelementptr inbounds nuw %struct.node, ptr %0, i64 %9
  %12 = load i8, ptr %11, align 8, !tbaa !5
  %13 = sext i8 %12 to i32
  %14 = getelementptr inbounds nuw i8, ptr %11, i64 4
  %15 = load i32, ptr %14, align 4, !tbaa !12
  %16 = getelementptr inbounds nuw i8, ptr %11, i64 8
  %17 = trunc nuw nsw i64 %9 to i32
  %18 = urem i32 %17, 3
  %19 = zext nneg i32 %18 to i64
  %20 = getelementptr inbounds nuw [3 x i16], ptr %16, i64 0, i64 %19
  %21 = load i16, ptr %20, align 2, !tbaa !13
  %22 = zext i16 %21 to i32
  %23 = getelementptr inbounds nuw i8, ptr %11, i64 24
  %24 = load float, ptr %23, align 8, !tbaa !15
  %25 = fmul float %24, 8.000000e+00
  %26 = fptosi float %25 to i32
  %27 = add i32 %10, %13
  %28 = add i32 %27, %15
  %29 = add i32 %28, %22
  %30 = add i32 %29, %26
  %31 = getelementptr inbounds nuw i8, ptr %11, i64 16
  %32 = load double, ptr %31, align 8, !tbaa !16
  %33 = fcmp ogt double %32, 0.000000e+00
  %34 = xor i32 %30, 5
  %35 = select i1 %33, i32 %34, i32 %30
  %36 = add nuw nsw i64 %9, 1
  %37 = icmp eq i64 %36, %5
  br i1 %37, label %6, label %8, !llvm.loop !17
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr captures(none)) #1

; Function Attrs: nofree noinline norecurse nosync nounwind optsize memory(none) uwtable
define dso_local i32 @swaps(i32 noundef %0) local_unnamed_addr #2 {
  %2 = icmp sgt i32 %0, 0
  br i1 %2, label %10, label %8

3:                                                ; preds = %10
  %4 = mul nsw i32 %14, 100
  %5 = mul nsw i32 %13, 10
  %6 = add i32 %15, %5
  %7 = add i32 %6, %4
  br label %8

8:                                                ; preds = %3, %1
  %9 = phi i32 [ 123, %1 ], [ %7, %3 ]
  ret i32 %9

10:                                               ; preds = %1, %10
  %11 = phi i32 [ %14, %10 ], [ 1, %1 ]
  %12 = phi i32 [ %16, %10 ], [ 0, %1 ]
  %13 = phi i32 [ %15, %10 ], [ 3, %1 ]
  %14 = phi i32 [ %13, %10 ], [ 2, %1 ]
  %15 = add nsw i32 %11, %12
  %16 = add nuw nsw i32 %12, 1
  %17 = icmp eq i32 %16, %0
  br i1 %17, label %3, label %10, !llvm.loop !20
}

; Function Attrs: mustprogress nofree noinline norecurse nosync nounwind optsize willreturn memory(none) uwtable
define dso_local range(i32 0, 512) i32 @fc(double noundef %0, double noundef %1) local_unnamed_addr #3 {
  %3 = fcmp olt double %0, %1
  %4 = zext i1 %3 to i32
  %5 = fcmp ole double %0, %1
  %6 = select i1 %5, i32 2, i32 0
  %7 = or disjoint i32 %6, %4
  %8 = fcmp ogt double %0, %1
  %9 = select i1 %8, i32 4, i32 0
  %10 = or disjoint i32 %7, %9
  %11 = fcmp oge double %0, %1
  %12 = select i1 %11, i32 8, i32 0
  %13 = or disjoint i32 %10, %12
  %14 = fcmp oeq double %0, %1
  %15 = select i1 %14, i32 16, i32 0
  %16 = or disjoint i32 %13, %15
  %17 = fcmp une double %0, %1
  %18 = select i1 %17, i32 32, i32 0
  %19 = or disjoint i32 %16, %18
  %20 = fcmp uno double %0, %1
  %21 = select i1 %20, i32 64, i32 0
  %22 = or i32 %19, %21
  %23 = fcmp one double %0, %1
  %24 = select i1 %23, i32 128, i32 0
  %25 = or i32 %22, %24
  %26 = select i1 %3, i32 0, i32 256
  %27 = or i32 %25, %26
  ret i32 %27
}

; Function Attrs: mustprogress nofree noinline norecurse nosync nounwind optsize willreturn memory(none) uwtable
define dso_local i64 @sh(i64 noundef %0, i32 noundef %1) local_unnamed_addr #3 {
  %3 = zext i32 %1 to i64
  %4 = ashr i64 %0, %3
  %5 = lshr i64 %0, %3
  %6 = and i32 %1, 7
  %7 = zext nneg i32 %6 to i64
  %8 = shl i64 %0, %7
  %9 = sdiv i64 %0, 7
  %10 = urem i64 %0, 11
  %11 = mul nsw i64 %9, -6
  %12 = add i64 %11, %0
  %13 = add i64 %12, %10
  %14 = add i64 %13, %5
  %15 = add i64 %14, %4
  %16 = add i64 %15, %8
  ret i64 %16
}

; Function Attrs: mustprogress nofree noinline norecurse nosync nounwind optsize willreturn memory(none) uwtable
define dso_local i32 @minmax(i32 noundef %0, i32 noundef %1, i32 noundef %2) local_unnamed_addr #3 {
  %4 = tail call i32 @llvm.smax.i32(i32 %0, i32 %1)
  %5 = tail call i32 @llvm.umin.i32(i32 %2, i32 10)
  %6 = tail call i32 @llvm.abs.i32(i32 %0, i1 true)
  %7 = add i32 %4, %6
  %8 = add i32 %7, %5
  ret i32 %8
}

; Function Attrs: nofree noinline norecurse nosync nounwind optsize memory(readwrite, argmem: none, inaccessiblemem: none) uwtable
define dso_local i32 @mem(i32 noundef %0) local_unnamed_addr #4 {
  %2 = alloca [64 x i8], align 16
  %3 = alloca [8 x i32], align 16
  call void @llvm.lifetime.start.p0(i64 64, ptr nonnull %2) #10
  call void @llvm.lifetime.start.p0(i64 32, ptr nonnull %3) #10
  call void @llvm.memset.p0.i64(ptr noundef nonnull align 16 dereferenceable(32) %3, i8 0, i64 32, i1 false)
  call void @llvm.memset.p0.i64(ptr noundef nonnull align 16 dereferenceable(32) %2, i8 7, i64 32, i1 false)
  %4 = getelementptr inbounds nuw i8, ptr %2, i64 32
  call void @llvm.memcpy.p0.p0.i64(ptr noundef nonnull align 16 dereferenceable(16) %4, ptr noundef nonnull align 16 dereferenceable(16) @bytes, i64 16, i1 false)
  %5 = and i32 %0, 7
  %6 = zext nneg i32 %5 to i64
  %7 = getelementptr inbounds nuw [8 x i32], ptr %3, i64 0, i64 %6
  store i32 %0, ptr %7, align 4, !tbaa !21
  br label %8

8:                                                ; preds = %1, %8
  %9 = phi i64 [ 0, %1 ], [ %15, %8 ]
  %10 = phi i32 [ 0, %1 ], [ %14, %8 ]
  %11 = getelementptr inbounds nuw [64 x i8], ptr %2, i64 0, i64 %9
  %12 = load i8, ptr %11, align 1, !tbaa !22
  %13 = zext i8 %12 to i32
  %14 = add nuw nsw i32 %10, %13
  %15 = add nuw nsw i64 %9, 1
  %16 = icmp eq i64 %15, 48
  br i1 %16, label %18, label %8, !llvm.loop !23

17:                                               ; preds = %18
  call void @llvm.lifetime.end.p0(i64 32, ptr nonnull %3) #10
  call void @llvm.lifetime.end.p0(i64 64, ptr nonnull %2) #10
  ret i32 %23

18:                                               ; preds = %8, %18
  %19 = phi i64 [ %24, %18 ], [ 0, %8 ]
  %20 = phi i32 [ %23, %18 ], [ %14, %8 ]
  %21 = getelementptr inbounds nuw [8 x i32], ptr %3, i64 0, i64 %19
  %22 = load i32, ptr %21, align 4, !tbaa !21
  %23 = add nsw i32 %22, %20
  %24 = add nuw nsw i64 %19, 1
  %25 = icmp eq i64 %24, 8
  br i1 %25, label %17, label %18, !llvm.loop !24
}

; Function Attrs: mustprogress nocallback nofree nounwind willreturn memory(argmem: write)
declare void @llvm.memset.p0.i64(ptr writeonly captures(none), i8, i64, i1 immarg) #5

; Function Attrs: mustprogress nocallback nofree nounwind willreturn memory(argmem: readwrite)
declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #6

; Function Attrs: mustprogress nofree noinline norecurse nosync nounwind optsize willreturn memory(none) uwtable
define dso_local float @flt(i32 noundef %0, i32 noundef %1, float noundef %2) local_unnamed_addr #3 {
  %4 = sitofp i32 %0 to float
  %5 = uitofp i32 %1 to float
  %6 = fdiv float %4, %5
  %7 = fadd float %2, %6
  %8 = fneg float %7
  %9 = fpext float %8 to double
  %10 = fptoui float %2 to i8
  %11 = uitofp i8 %10 to double
  %12 = tail call double @llvm.fmuladd.f64(double %9, double 3.000000e+00, double %11)
  %13 = fptrunc double %12 to float
  ret float %13
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare double @llvm.fmuladd.f64(double, double, double) #7

; Function Attrs: mustprogress nofree noinline norecurse nosync nounwind optsize willreturn memory(none) uwtable
define dso_local range(i32 0, 8) i32 @bools(i32 noundef %0, i32 noundef %1) local_unnamed_addr #3 {
  %3 = icmp sgt i32 %0, 3
  %4 = icmp slt i32 %1, 2
  %5 = xor i1 %3, true
  %6 = and i1 %4, %5
  %7 = zext i1 %6 to i32
  %8 = or i1 %3, %4
  %9 = select i1 %8, i32 2, i32 0
  %10 = select i1 %3, i32 4, i32 0
  %11 = or disjoint i32 %10, %7
  %12 = or disjoint i32 %11, %9
  ret i32 %12
}

; Function Attrs: nofree norecurse nosync nounwind optsize memory(readwrite, inaccessiblemem: none) uwtable
define dso_local range(i32 0, 251) i32 @main(i32 noundef %0, ptr noundef readonly captures(none) %1) local_unnamed_addr #8 {
  %3 = tail call i32 @walk(ptr noundef nonnull @nodes, i32 noundef 3) #11
  %4 = sext i32 %3 to i64
  %5 = mul nsw i64 %4, 31
  %6 = add nsw i64 %5, 16337
  %7 = tail call i32 @swaps(i32 noundef 7) #11
  %8 = sext i32 %7 to i64
  %9 = add nsw i64 %6, %8
  %10 = mul nsw i64 %9, 31
  %11 = tail call i32 @swaps(i32 noundef 0) #11
  %12 = sext i32 %11 to i64
  %13 = add nsw i64 %10, %12
  %14 = mul nsw i64 %13, 31
  %15 = tail call i32 @fc(double noundef 1.000000e+00, double noundef 2.000000e+00) #11
  %16 = zext nneg i32 %15 to i64
  %17 = add nsw i64 %14, %16
  %18 = mul nsw i64 %17, 31
  %19 = tail call i32 @fc(double noundef 2.000000e+00, double noundef 1.000000e+00) #11
  %20 = zext nneg i32 %19 to i64
  %21 = add nsw i64 %18, %20
  %22 = mul nsw i64 %21, 31
  %23 = tail call i32 @fc(double noundef 3.000000e+00, double noundef 3.000000e+00) #11
  %24 = zext nneg i32 %23 to i64
  %25 = add nsw i64 %22, %24
  %26 = mul nsw i64 %25, 31
  %27 = tail call i32 @fc(double noundef 0x7FF8000000000000, double noundef 1.000000e+00) #11
  %28 = zext nneg i32 %27 to i64
  %29 = add nsw i64 %26, %28
  %30 = mul i64 %29, 31
  %31 = tail call i64 @sh(i64 noundef -1234567890123, i32 noundef 5) #11
  %32 = add i64 %30, %31
  %33 = mul i64 %32, 31
  %34 = tail call i64 @sh(i64 noundef 999999, i32 noundef 13) #11
  %35 = add i64 %33, %34
  %36 = mul i64 %35, 31
  %37 = tail call i32 @minmax(i32 noundef -7, i32 noundef 3, i32 noundef 100) #11
  %38 = sext i32 %37 to i64
  %39 = add i64 %36, %38
  %40 = mul i64 %39, 31
  %41 = tail call i32 @minmax(i32 noundef 9, i32 noundef -3, i32 noundef 2) #11
  %42 = sext i32 %41 to i64
  %43 = add i64 %40, %42
  %44 = mul i64 %43, 31
  %45 = tail call i32 @mem(i32 noundef 13) #11
  %46 = sext i32 %45 to i64
  %47 = add i64 %44, %46
  %48 = mul i64 %47, 31
  %49 = tail call float @flt(i32 noundef 7, i32 noundef 3, float noundef 2.500000e+00) #11
  %50 = fmul float %49, 1.000000e+03
  %51 = fptosi float %50 to i32
  %52 = sext i32 %51 to i64
  %53 = add i64 %48, %52
  %54 = mul i64 %53, 31
  %55 = tail call i32 @bools(i32 noundef 5, i32 noundef 0) #11
  %56 = zext nneg i32 %55 to i64
  %57 = add i64 %54, %56
  %58 = mul i64 %57, 31
  %59 = tail call i32 @bools(i32 noundef 1, i32 noundef 9) #11
  %60 = zext nneg i32 %59 to i64
  %61 = add i64 %58, %60
  %62 = mul i64 %61, 31
  %63 = tail call i32 @bools(i32 noundef 8, i32 noundef 8) #11
  %64 = zext nneg i32 %63 to i64
  %65 = add i64 %62, %64
  %66 = mul i64 %65, 31
  %67 = sext i32 %0 to i64
  %68 = add i64 %66, %67
  %69 = mul i64 %68, 31
  %70 = load ptr, ptr %1, align 8, !tbaa !25
  %71 = icmp ne ptr %70, null
  %72 = zext i1 %71 to i64
  %73 = add i64 %69, %72
  %74 = lshr i64 %73, 17
  %75 = lshr i64 %73, 41
  %76 = xor i64 %75, %74
  %77 = xor i64 %76, %73
  %78 = urem i64 %77, 251
  %79 = trunc nuw nsw i64 %78 to i32
  ret i32 %79
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.smax.i32(i32, i32) #9

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umin.i32(i32, i32) #9

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.abs.i32(i32, i1 immarg) #9

attributes #0 = { nofree noinline norecurse nosync nounwind optsize memory(argmem: read) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #2 = { nofree noinline norecurse nosync nounwind optsize memory(none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { mustprogress nofree noinline norecurse nosync nounwind optsize willreturn memory(none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #4 = { nofree noinline norecurse nosync nounwind optsize memory(readwrite, argmem: none, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #5 = { mustprogress nocallback nofree nounwind willreturn memory(argmem: write) }
attributes #6 = { mustprogress nocallback nofree nounwind willreturn memory(argmem: readwrite) }
attributes #7 = { mustprogress nocallback nofree nosync nounwind speculatable willreturn memory(none) }
attributes #8 = { nofree norecurse nosync nounwind optsize memory(readwrite, inaccessiblemem: none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #9 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
attributes #10 = { nounwind }
attributes #11 = { optsize }

!llvm.module.flags = !{!0, !1, !2, !3}
!llvm.ident = !{!4}

!0 = !{i32 1, !"wchar_size", i32 4}
!1 = !{i32 8, !"PIC Level", i32 2}
!2 = !{i32 7, !"PIE Level", i32 2}
!3 = !{i32 7, !"uwtable", i32 2}
!4 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!5 = !{!6, !7, i64 0}
!6 = !{!"node", !7, i64 0, !9, i64 4, !7, i64 8, !10, i64 16, !11, i64 24}
!7 = !{!"omnipotent char", !8, i64 0}
!8 = !{!"Simple C/C++ TBAA"}
!9 = !{!"int", !7, i64 0}
!10 = !{!"double", !7, i64 0}
!11 = !{!"float", !7, i64 0}
!12 = !{!6, !9, i64 4}
!13 = !{!14, !14, i64 0}
!14 = !{!"short", !7, i64 0}
!15 = !{!6, !11, i64 24}
!16 = !{!6, !10, i64 16}
!17 = distinct !{!17, !18, !19}
!18 = !{!"llvm.loop.mustprogress"}
!19 = !{!"llvm.loop.unroll.disable"}
!20 = distinct !{!20, !18, !19}
!21 = !{!9, !9, i64 0}
!22 = !{!7, !7, i64 0}
!23 = distinct !{!23, !18, !19}
!24 = distinct !{!24, !18, !19}
!25 = !{!26, !26, i64 0}
!26 = !{!"p1 omnipotent char", !27, i64 0}
!27 = !{!"any pointer", !7, i64 0}
