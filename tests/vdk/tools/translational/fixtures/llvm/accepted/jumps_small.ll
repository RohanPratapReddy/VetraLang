; ModuleID = 'jumps.c'
source_filename = "jumps.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

@switch.table.main = private unnamed_addr constant [6 x i32] [i32 7, i32 11, i32 12, i32 3, i32 3, i32 9], align 4

; Function Attrs: nofree norecurse nosync nounwind optsize memory(none) uwtable
define dso_local range(i32 0, 251) i32 @main() local_unnamed_addr #0 {
  br label %3

1:                                                ; preds = %87
  %2 = urem i32 %91, 251
  ret i32 %2

3:                                                ; preds = %0, %87
  %4 = phi i32 [ -3, %0 ], [ %93, %87 ]
  %5 = phi i32 [ 1, %0 ], [ %92, %87 ]
  %6 = phi i32 [ 0, %0 ], [ %91, %87 ]
  %7 = tail call i32 @llvm.umin.i32(i32 %4, i32 9)
  %8 = add nuw nsw i32 %7, 1
  %9 = tail call i32 @llvm.umin.i32(i32 %4, i32 9)
  %10 = zext nneg i32 %9 to i33
  %11 = add nsw i32 %7, -1
  %12 = zext i32 %11 to i33
  %13 = mul i33 %10, %12
  %14 = lshr i33 %13, 1
  %15 = trunc nuw i33 %14 to i32
  %16 = add i32 %8, %15
  %17 = mul i32 %6, 31
  %18 = and i32 %5, 3
  switch i32 %18, label %30 [
    i32 0, label %19
    i32 3, label %23
    i32 2, label %24
    i32 1, label %25
  ]

19:                                               ; preds = %25, %3
  %20 = phi i32 [ %5, %3 ], [ %28, %25 ]
  %21 = phi i32 [ %18, %3 ], [ %27, %25 ]
  %22 = add nsw i32 %21, 10
  br label %25

23:                                               ; preds = %3
  br label %25

24:                                               ; preds = %3
  br label %25

25:                                               ; preds = %24, %23, %19, %3
  %26 = phi i32 [ %5, %3 ], [ %20, %19 ], [ %5, %23 ], [ %5, %24 ]
  %27 = phi i32 [ %18, %3 ], [ %22, %19 ], [ 6, %23 ], [ 3, %24 ]
  %28 = add nsw i32 %26, -4
  %29 = icmp sgt i32 %26, 4
  br i1 %29, label %19, label %31, !llvm.loop !5

30:                                               ; preds = %3
  unreachable

31:                                               ; preds = %25
  %32 = add i32 %27, %17
  %33 = mul i32 %32, 31
  %34 = add nuw nsw i32 %5, 2
  %35 = tail call i32 @llvm.smin.i32(i32 range(i32 -2147483648, 14) %5, i32 3)
  %36 = sub nsw i32 %34, %35
  %37 = udiv i32 %36, 3
  %38 = mul i32 %37, 7
  %39 = add nuw nsw i32 %5, 10
  %40 = add i32 %39, %38
  %41 = add i32 %40, %33
  %42 = mul i32 %41, 31
  %43 = icmp samesign ult i32 %5, 3
  %44 = icmp eq i32 %5, 3
  %45 = select i1 %44, i32 1, i32 %16
  %46 = select i1 %43, i32 -1, i32 %45
  %47 = add i32 %46, %42
  %48 = mul i32 %47, 31
  %49 = urem i32 %5, 5
  %50 = tail call i32 @llvm.umax.i32(i32 %49, i32 1)
  %51 = mul nuw nsw i32 %50, 101
  %52 = add nsw i32 %50, -1
  %53 = zext nneg i32 %52 to i33
  %54 = add nsw i32 %50, -2
  %55 = zext i32 %54 to i33
  %56 = mul i33 %53, %55
  %57 = lshr i33 %56, 1
  %58 = trunc nuw i33 %57 to i32
  %59 = add nsw i32 %51, -101
  %60 = add i32 %59, %58
  %61 = add i32 %60, %48
  %62 = mul i32 %61, 31
  %63 = urem i32 %5, 7
  %64 = icmp samesign ult i32 %63, 6
  br i1 %64, label %65, label %69

65:                                               ; preds = %31
  %66 = zext nneg i32 %63 to i64
  %67 = getelementptr inbounds nuw [6 x i32], ptr @switch.table.main, i64 0, i64 %66
  %68 = load i32, ptr %67, align 4
  br label %69

69:                                               ; preds = %31, %65
  %70 = phi i32 [ %68, %65 ], [ 3, %31 ]
  %71 = add i32 %70, %62
  %72 = mul i32 %71, 31
  %73 = add nuw nsw i32 %63, %49
  switch i32 %49, label %86 [
    i32 1, label %74
    i32 2, label %76
    i32 3, label %79
  ]

74:                                               ; preds = %69
  %75 = icmp eq i32 %63, 1
  br i1 %75, label %87, label %86

76:                                               ; preds = %84, %69
  %77 = phi i32 [ %85, %84 ], [ 0, %69 ]
  %78 = icmp eq i32 %77, %63
  br i1 %78, label %87, label %79

79:                                               ; preds = %76, %69
  %80 = phi i32 [ %77, %76 ], [ %73, %69 ]
  %81 = icmp sgt i32 %80, 4
  br i1 %81, label %82, label %84

82:                                               ; preds = %79
  %83 = add nuw nsw i32 %80, 50
  br label %87

84:                                               ; preds = %79
  %85 = add nsw i32 %80, 1
  br label %76, !llvm.loop !8

86:                                               ; preds = %74, %69
  br label %87

87:                                               ; preds = %74, %76, %82, %86
  %88 = phi i32 [ %73, %86 ], [ %83, %82 ], [ 11, %74 ], [ 20, %76 ]
  %89 = add i32 %88, %72
  %90 = mul i32 %89, 31
  %91 = add i32 %90, %5
  %92 = add nuw nsw i32 %5, 1
  %93 = add nsw i32 %4, 1
  %94 = icmp eq i32 %93, 10
  br i1 %94, label %1, label %3, !llvm.loop !9
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.smin.i32(i32, i32) #1

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umax.i32(i32, i32) #1

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.umin.i32(i32, i32) #1

attributes #0 = { nofree norecurse nosync nounwind optsize memory(none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }

!llvm.module.flags = !{!0, !1, !2, !3}
!llvm.ident = !{!4}

!0 = !{i32 1, !"wchar_size", i32 4}
!1 = !{i32 8, !"PIC Level", i32 2}
!2 = !{i32 7, !"PIE Level", i32 2}
!3 = !{i32 7, !"uwtable", i32 2}
!4 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!5 = distinct !{!5, !6, !7}
!6 = !{!"llvm.loop.mustprogress"}
!7 = !{!"llvm.loop.unroll.disable"}
!8 = distinct !{!8, !7}
!9 = distinct !{!9, !6, !7}
