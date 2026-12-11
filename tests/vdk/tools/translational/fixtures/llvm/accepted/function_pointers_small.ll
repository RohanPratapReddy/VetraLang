; ModuleID = 'function_pointers.c'
source_filename = "function_pointers.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

%struct.op = type { ptr, ptr, ptr }

@__const.main.local = private unnamed_addr constant [2 x ptr] [ptr @add, ptr @mul], align 16
@ops = internal unnamed_addr constant [3 x %struct.op] [%struct.op { ptr @.str, ptr @add, ptr @sub }, %struct.op { ptr @.str.1, ptr @sub, ptr @mul }, %struct.op { ptr @.str.2, ptr @mul, ptr @add }], align 16
@table = internal unnamed_addr constant [4 x ptr] [ptr @add, ptr @sub, ptr @mul, ptr null], align 16
@.str = private unnamed_addr constant [4 x i8] c"add\00", align 1
@.str.1 = private unnamed_addr constant [4 x i8] c"sub\00", align 1
@.str.2 = private unnamed_addr constant [4 x i8] c"mul\00", align 1

; Function Attrs: nounwind optsize uwtable
define dso_local range(i32 -252, 253) i32 @main() local_unnamed_addr #0 {
  br label %3

1:                                                ; preds = %35
  %2 = srem i32 %55, 253
  ret i32 %2

3:                                                ; preds = %0, %35
  %4 = phi i32 [ 0, %0 ], [ %42, %35 ]
  %5 = phi i32 [ 0, %0 ], [ %55, %35 ]
  %6 = trunc nuw nsw i32 %4 to i8
  %7 = urem i8 %6, 3
  %8 = zext nneg i8 %7 to i64
  %9 = getelementptr inbounds nuw [4 x ptr], ptr @table, i64 0, i64 %8
  %10 = load ptr, ptr %9, align 8, !tbaa !5
  %11 = mul nsw i32 %5, 3
  %12 = tail call i32 %10(i32 noundef range(i32 -2147483648, 9) %4, i32 noundef 7) #2
  %13 = tail call i32 %10(i32 noundef 2, i32 noundef %4) #2
  %14 = tail call i32 %10(i32 noundef %4, i32 noundef %4) #2
  %15 = getelementptr inbounds nuw [3 x %struct.op], ptr @ops, i64 0, i64 %8
  %16 = getelementptr inbounds nuw i8, ptr %15, i64 8
  %17 = load ptr, ptr %16, align 8, !tbaa !9
  %18 = tail call i32 %17(i32 noundef %4, i32 noundef 3) #2
  %19 = getelementptr inbounds nuw i8, ptr %15, i64 16
  %20 = load ptr, ptr %19, align 8, !tbaa !12
  %21 = tail call i32 %20(i32 noundef 5, i32 noundef %4) #2
  %22 = load ptr, ptr %15, align 8, !tbaa !13
  %23 = load i8, ptr %22, align 1, !tbaa !14
  %24 = icmp eq i8 %23, 0
  br i1 %24, label %35, label %25

25:                                               ; preds = %3, %25
  %26 = phi i8 [ %33, %25 ], [ %23, %3 ]
  %27 = phi i32 [ %32, %25 ], [ 0, %3 ]
  %28 = phi ptr [ %30, %25 ], [ %22, %3 ]
  %29 = mul nsw i32 %27, 7
  %30 = getelementptr inbounds nuw i8, ptr %28, i64 1
  %31 = sext i8 %26 to i32
  %32 = add nsw i32 %29, %31
  %33 = load i8, ptr %30, align 1, !tbaa !14
  %34 = icmp eq i8 %33, 0
  br i1 %34, label %35, label %25, !llvm.loop !15

35:                                               ; preds = %25, %3
  %36 = phi i32 [ 0, %3 ], [ %32, %25 ]
  %37 = and i32 %4, 1
  %38 = zext nneg i32 %37 to i64
  %39 = getelementptr inbounds nuw [2 x ptr], ptr @__const.main.local, i64 0, i64 %38
  %40 = load ptr, ptr %39, align 8, !tbaa !5
  %41 = tail call i32 %40(i32 noundef %4, i32 noundef 9) #2
  %42 = add nuw nsw i32 %4, 1
  %43 = add nsw i32 %11, 41
  %44 = add i32 %43, %12
  %45 = add i32 %44, %13
  %46 = add i32 %45, %14
  %47 = add i32 %46, %18
  %48 = add i32 %47, %21
  %49 = add i32 %48, %36
  %50 = add i32 %49, %41
  %51 = icmp eq i8 %7, 0
  %52 = select i1 %51, i32 6, i32 1
  %53 = add nsw i32 %50, %52
  %54 = add nsw i32 %53, 1
  %55 = srem i32 %54, 1000003
  %56 = icmp eq i32 %42, 9
  br i1 %56, label %1, label %3, !llvm.loop !18
}

; Function Attrs: mustprogress nofree norecurse nosync nounwind optsize willreturn memory(none) uwtable
define internal i32 @add(i32 noundef %0, i32 noundef %1) #1 {
  %3 = add nsw i32 %1, %0
  ret i32 %3
}

; Function Attrs: mustprogress nofree norecurse nosync nounwind optsize willreturn memory(none) uwtable
define internal i32 @mul(i32 noundef %0, i32 noundef %1) #1 {
  %3 = mul nsw i32 %1, %0
  ret i32 %3
}

; Function Attrs: mustprogress nofree norecurse nosync nounwind optsize willreturn memory(none) uwtable
define internal i32 @sub(i32 noundef %0, i32 noundef %1) #1 {
  %3 = sub nsw i32 %0, %1
  ret i32 %3
}

attributes #0 = { nounwind optsize uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { mustprogress nofree norecurse nosync nounwind optsize willreturn memory(none) uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #2 = { nounwind optsize }

!llvm.module.flags = !{!0, !1, !2, !3}
!llvm.ident = !{!4}

!0 = !{i32 1, !"wchar_size", i32 4}
!1 = !{i32 8, !"PIC Level", i32 2}
!2 = !{i32 7, !"PIE Level", i32 2}
!3 = !{i32 7, !"uwtable", i32 2}
!4 = !{!"Ubuntu clang version 21.1.8 (6ubuntu1)"}
!5 = !{!6, !6, i64 0}
!6 = !{!"any pointer", !7, i64 0}
!7 = !{!"omnipotent char", !8, i64 0}
!8 = !{!"Simple C/C++ TBAA"}
!9 = !{!10, !6, i64 8}
!10 = !{!"op", !11, i64 0, !6, i64 8, !6, i64 16}
!11 = !{!"p1 omnipotent char", !6, i64 0}
!12 = !{!10, !6, i64 16}
!13 = !{!10, !11, i64 0}
!14 = !{!7, !7, i64 0}
!15 = distinct !{!15, !16, !17}
!16 = !{!"llvm.loop.mustprogress"}
!17 = !{!"llvm.loop.unroll.disable"}
!18 = distinct !{!18, !16, !17}
