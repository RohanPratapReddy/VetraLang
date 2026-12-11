; ModuleID = 'structure_values.c'
source_filename = "structure_values.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

%struct.pair = type { i64, i64 }
%struct.big = type { [9 x i32], %struct.pair }
%struct.small = type { i8, i16 }
%union.mix = type { i32 }

@__const.main.s = private unnamed_addr constant { i8, i8, i16 } { i8 5, i8 0, i16 -7 }, align 2
@global_pair = internal global %struct.pair { i64 3, i64 4 }, align 8

; Function Attrs: noinline nounwind optnone uwtable
define dso_local i32 @main() #0 {
  %1 = alloca i32, align 4
  %2 = alloca i64, align 8
  %3 = alloca %struct.big, align 8
  %4 = alloca %struct.small, align 2
  %5 = alloca %struct.pair, align 8
  %6 = alloca %struct.pair, align 8
  %7 = alloca %struct.pair, align 8
  %8 = alloca %struct.pair, align 8
  %9 = alloca %struct.pair, align 8
  %10 = alloca %struct.pair, align 8
  %11 = alloca %struct.pair, align 8
  %12 = alloca %struct.pair, align 8
  %13 = alloca %struct.pair, align 8
  %14 = alloca %union.mix, align 4
  %15 = alloca ptr, align 8
  %16 = alloca %struct.pair, align 8
  %17 = alloca %struct.pair, align 8
  %18 = alloca %struct.pair, align 8
  %19 = alloca [4 x i32], align 4
  %20 = alloca ptr, align 8
  %21 = alloca %struct.pair, align 8
  store i32 0, ptr %1, align 4
  store i64 0, ptr %2, align 8
  call void @grow(ptr dead_on_unwind writable sret(%struct.big) align 8 %3, i32 noundef 3)
  call void @llvm.memcpy.p0.p0.i64(ptr align 2 %4, ptr align 2 @__const.main.s, i64 4, i1 false)
  %22 = load i32, ptr %4, align 2
  %23 = call i64 @total(ptr noundef byval(%struct.big) align 8 %3, i32 %22)
  %24 = load i64, ptr %2, align 8
  %25 = add nsw i64 %24, %23
  store i64 %25, ptr %2, align 8
  %26 = getelementptr inbounds nuw %struct.big, ptr %3, i32 0, i32 0
  %27 = getelementptr inbounds [9 x i32], ptr %26, i64 0, i64 8
  %28 = load i32, ptr %27, align 8
  %29 = sext i32 %28 to i64
  %30 = load i64, ptr %2, align 8
  %31 = add nsw i64 %30, %29
  store i64 %31, ptr %2, align 8
  %32 = call { i64, i64 } @make(i64 noundef 1, i64 noundef 2)
  %33 = getelementptr inbounds nuw { i64, i64 }, ptr %6, i32 0, i32 0
  %34 = extractvalue { i64, i64 } %32, 0
  store i64 %34, ptr %33, align 8
  %35 = getelementptr inbounds nuw { i64, i64 }, ptr %6, i32 0, i32 1
  %36 = extractvalue { i64, i64 } %32, 1
  store i64 %36, ptr %35, align 8
  %37 = getelementptr inbounds nuw { i64, i64 }, ptr %6, i32 0, i32 0
  %38 = load i64, ptr %37, align 8
  %39 = getelementptr inbounds nuw { i64, i64 }, ptr %6, i32 0, i32 1
  %40 = load i64, ptr %39, align 8
  %41 = call { i64, i64 } @swap(i64 %38, i64 %40)
  %42 = getelementptr inbounds nuw { i64, i64 }, ptr %5, i32 0, i32 0
  %43 = extractvalue { i64, i64 } %41, 0
  store i64 %43, ptr %42, align 8
  %44 = getelementptr inbounds nuw { i64, i64 }, ptr %5, i32 0, i32 1
  %45 = extractvalue { i64, i64 } %41, 1
  store i64 %45, ptr %44, align 8
  %46 = load i64, ptr %2, align 8
  %47 = mul nsw i64 %46, 5
  %48 = getelementptr inbounds nuw %struct.pair, ptr %5, i32 0, i32 0
  %49 = load i64, ptr %48, align 8
  %50 = mul nsw i64 %49, 10
  %51 = add nsw i64 %47, %50
  %52 = getelementptr inbounds nuw %struct.pair, ptr %5, i32 0, i32 1
  %53 = load i64, ptr %52, align 8
  %54 = add nsw i64 %51, %53
  store i64 %54, ptr %2, align 8
  %55 = getelementptr inbounds nuw { i64, i64 }, ptr %5, i32 0, i32 0
  %56 = load i64, ptr %55, align 8
  %57 = getelementptr inbounds nuw { i64, i64 }, ptr %5, i32 0, i32 1
  %58 = load i64, ptr %57, align 8
  %59 = call { i64, i64 } @swap(i64 %56, i64 %58)
  %60 = getelementptr inbounds nuw { i64, i64 }, ptr %7, i32 0, i32 0
  %61 = extractvalue { i64, i64 } %59, 0
  store i64 %61, ptr %60, align 8
  %62 = getelementptr inbounds nuw { i64, i64 }, ptr %7, i32 0, i32 1
  %63 = extractvalue { i64, i64 } %59, 1
  store i64 %63, ptr %62, align 8
  call void @llvm.memcpy.p0.p0.i64(ptr align 8 %5, ptr align 8 %7, i64 16, i1 false)
  %64 = load i64, ptr %2, align 8
  %65 = mul nsw i64 %64, 5
  %66 = getelementptr inbounds nuw %struct.pair, ptr %5, i32 0, i32 0
  %67 = load i64, ptr %66, align 8
  %68 = mul nsw i64 %67, 10
  %69 = add nsw i64 %65, %68
  %70 = getelementptr inbounds nuw %struct.pair, ptr %5, i32 0, i32 1
  %71 = load i64, ptr %70, align 8
  %72 = add nsw i64 %69, %71
  store i64 %72, ptr %2, align 8
  %73 = call { i64, i64 } @make(i64 noundef 7, i64 noundef 8)
  %74 = getelementptr inbounds nuw { i64, i64 }, ptr %8, i32 0, i32 0
  %75 = extractvalue { i64, i64 } %73, 0
  store i64 %75, ptr %74, align 8
  %76 = getelementptr inbounds nuw { i64, i64 }, ptr %8, i32 0, i32 1
  %77 = extractvalue { i64, i64 } %73, 1
  store i64 %77, ptr %76, align 8
  %78 = getelementptr inbounds nuw %struct.pair, ptr %8, i32 0, i32 1
  %79 = load i64, ptr %78, align 8
  %80 = call { i64, i64 } @make(i64 noundef 9, i64 noundef 10)
  %81 = getelementptr inbounds nuw { i64, i64 }, ptr %11, i32 0, i32 0
  %82 = extractvalue { i64, i64 } %80, 0
  store i64 %82, ptr %81, align 8
  %83 = getelementptr inbounds nuw { i64, i64 }, ptr %11, i32 0, i32 1
  %84 = extractvalue { i64, i64 } %80, 1
  store i64 %84, ptr %83, align 8
  %85 = getelementptr inbounds nuw { i64, i64 }, ptr %11, i32 0, i32 0
  %86 = load i64, ptr %85, align 8
  %87 = getelementptr inbounds nuw { i64, i64 }, ptr %11, i32 0, i32 1
  %88 = load i64, ptr %87, align 8
  %89 = call { i64, i64 } @swap(i64 %86, i64 %88)
  %90 = getelementptr inbounds nuw { i64, i64 }, ptr %10, i32 0, i32 0
  %91 = extractvalue { i64, i64 } %89, 0
  store i64 %91, ptr %90, align 8
  %92 = getelementptr inbounds nuw { i64, i64 }, ptr %10, i32 0, i32 1
  %93 = extractvalue { i64, i64 } %89, 1
  store i64 %93, ptr %92, align 8
  %94 = getelementptr inbounds nuw { i64, i64 }, ptr %10, i32 0, i32 0
  %95 = load i64, ptr %94, align 8
  %96 = getelementptr inbounds nuw { i64, i64 }, ptr %10, i32 0, i32 1
  %97 = load i64, ptr %96, align 8
  %98 = call { i64, i64 } @swap(i64 %95, i64 %97)
  %99 = getelementptr inbounds nuw { i64, i64 }, ptr %9, i32 0, i32 0
  %100 = extractvalue { i64, i64 } %98, 0
  store i64 %100, ptr %99, align 8
  %101 = getelementptr inbounds nuw { i64, i64 }, ptr %9, i32 0, i32 1
  %102 = extractvalue { i64, i64 } %98, 1
  store i64 %102, ptr %101, align 8
  %103 = getelementptr inbounds nuw %struct.pair, ptr %9, i32 0, i32 0
  %104 = load i64, ptr %103, align 8
  %105 = add nsw i64 %79, %104
  %106 = load i64, ptr %2, align 8
  %107 = add nsw i64 %106, %105
  store i64 %107, ptr %2, align 8
  %108 = load i64, ptr %2, align 8
  %109 = and i64 %108, 1
  %110 = icmp ne i64 %109, 0
  br i1 %110, label %111, label %117

111:                                              ; preds = %0
  %112 = call { i64, i64 } @make(i64 noundef 100, i64 noundef 200)
  %113 = getelementptr inbounds nuw { i64, i64 }, ptr %12, i32 0, i32 0
  %114 = extractvalue { i64, i64 } %112, 0
  store i64 %114, ptr %113, align 8
  %115 = getelementptr inbounds nuw { i64, i64 }, ptr %12, i32 0, i32 1
  %116 = extractvalue { i64, i64 } %112, 1
  store i64 %116, ptr %115, align 8
  br label %118

117:                                              ; preds = %0
  call void @llvm.memcpy.p0.p0.i64(ptr align 8 %12, ptr align 8 @global_pair, i64 16, i1 false)
  br label %118

118:                                              ; preds = %117, %111
  %119 = getelementptr inbounds nuw %struct.pair, ptr %12, i32 0, i32 0
  %120 = load i64, ptr %119, align 8
  %121 = getelementptr inbounds nuw %struct.pair, ptr %12, i32 0, i32 1
  %122 = load i64, ptr %121, align 8
  %123 = sub nsw i64 %120, %122
  %124 = load i64, ptr %2, align 8
  %125 = add nsw i64 %124, %123
  store i64 %125, ptr %2, align 8
  %126 = load i64, ptr @global_pair, align 8
  %127 = load i64, ptr getelementptr inbounds nuw ({ i64, i64 }, ptr @global_pair, i32 0, i32 1), align 8
  %128 = call { i64, i64 } @take_global(i64 %126, i64 %127)
  %129 = getelementptr inbounds nuw { i64, i64 }, ptr %13, i32 0, i32 0
  %130 = extractvalue { i64, i64 } %128, 0
  store i64 %130, ptr %129, align 8
  %131 = getelementptr inbounds nuw { i64, i64 }, ptr %13, i32 0, i32 1
  %132 = extractvalue { i64, i64 } %128, 1
  store i64 %132, ptr %131, align 8
  %133 = load i64, ptr %2, align 8
  %134 = mul nsw i64 %133, 3
  %135 = getelementptr inbounds nuw %struct.pair, ptr %13, i32 0, i32 0
  %136 = load i64, ptr %135, align 8
  %137 = mul nsw i64 %136, 100
  %138 = add nsw i64 %134, %137
  %139 = load i64, ptr @global_pair, align 8
  %140 = add nsw i64 %138, %139
  store i64 %140, ptr %2, align 8
  %141 = call i32 @pack(i32 noundef 16909060)
  %142 = getelementptr inbounds nuw %union.mix, ptr %14, i32 0, i32 0
  store i32 %141, ptr %142, align 4
  %143 = getelementptr inbounds [4 x i8], ptr %14, i64 0, i64 1
  %144 = load i8, ptr %143, align 1
  %145 = zext i8 %144 to i32
  %146 = mul nsw i32 %145, 1000
  %147 = sext i32 %146 to i64
  %148 = load i64, ptr %2, align 8
  %149 = add nsw i64 %148, %147
  store i64 %149, ptr %2, align 8
  store ptr @make, ptr %15, align 8
  %150 = load ptr, ptr %15, align 8
  %151 = call { i64, i64 } %150(i64 noundef 11, i64 noundef 12)
  %152 = getelementptr inbounds nuw { i64, i64 }, ptr %16, i32 0, i32 0
  %153 = extractvalue { i64, i64 } %151, 0
  store i64 %153, ptr %152, align 8
  %154 = getelementptr inbounds nuw { i64, i64 }, ptr %16, i32 0, i32 1
  %155 = extractvalue { i64, i64 } %151, 1
  store i64 %155, ptr %154, align 8
  %156 = getelementptr inbounds nuw %struct.pair, ptr %16, i32 0, i32 0
  %157 = load i64, ptr %156, align 8
  %158 = load ptr, ptr %15, align 8
  %159 = call { i64, i64 } %158(i64 noundef 13, i64 noundef 14)
  %160 = getelementptr inbounds nuw { i64, i64 }, ptr %17, i32 0, i32 0
  %161 = extractvalue { i64, i64 } %159, 0
  store i64 %161, ptr %160, align 8
  %162 = getelementptr inbounds nuw { i64, i64 }, ptr %17, i32 0, i32 1
  %163 = extractvalue { i64, i64 } %159, 1
  store i64 %163, ptr %162, align 8
  %164 = getelementptr inbounds nuw %struct.pair, ptr %17, i32 0, i32 1
  %165 = load i64, ptr %164, align 8
  %166 = add nsw i64 %157, %165
  %167 = load i64, ptr %2, align 8
  %168 = add nsw i64 %167, %166
  store i64 %168, ptr %2, align 8
  %169 = getelementptr inbounds nuw %struct.pair, ptr %18, i32 0, i32 0
  %170 = load i64, ptr %2, align 8
  %171 = and i64 %170, 15
  store i64 %171, ptr %169, align 8
  %172 = getelementptr inbounds nuw %struct.pair, ptr %18, i32 0, i32 1
  store i64 2, ptr %172, align 8
  %173 = getelementptr inbounds nuw %struct.pair, ptr %18, i32 0, i32 0
  %174 = load i64, ptr %173, align 8
  store i32 1, ptr %19, align 4
  %175 = getelementptr inbounds i32, ptr %19, i64 1
  store i32 2, ptr %175, align 4
  %176 = getelementptr inbounds i32, ptr %19, i64 2
  store i32 3, ptr %176, align 4
  %177 = getelementptr inbounds i32, ptr %19, i64 3
  store i32 4, ptr %177, align 4
  %178 = load i64, ptr %2, align 8
  %179 = and i64 %178, 3
  %180 = getelementptr inbounds [4 x i32], ptr %19, i64 0, i64 %179
  %181 = load i32, ptr %180, align 4
  %182 = sext i32 %181 to i64
  %183 = add nsw i64 %174, %182
  %184 = load i64, ptr %2, align 8
  %185 = add nsw i64 %184, %183
  store i64 %185, ptr %2, align 8
  %186 = getelementptr inbounds nuw %struct.pair, ptr %21, i32 0, i32 0
  store i64 6, ptr %186, align 8
  %187 = getelementptr inbounds nuw %struct.pair, ptr %21, i32 0, i32 1
  store i64 7, ptr %187, align 8
  store ptr %21, ptr %20, align 8
  %188 = load ptr, ptr %20, align 8
  %189 = getelementptr inbounds nuw %struct.pair, ptr %188, i32 0, i32 0
  %190 = load i64, ptr %189, align 8
  %191 = add nsw i64 %190, 1
  store i64 %191, ptr %189, align 8
  %192 = load ptr, ptr %20, align 8
  %193 = getelementptr inbounds nuw %struct.pair, ptr %192, i32 0, i32 0
  %194 = load i64, ptr %193, align 8
  %195 = load ptr, ptr %20, align 8
  %196 = getelementptr inbounds nuw %struct.pair, ptr %195, i32 0, i32 1
  %197 = load i64, ptr %196, align 8
  %198 = mul nsw i64 %194, %197
  %199 = load i64, ptr %2, align 8
  %200 = add nsw i64 %199, %198
  store i64 %200, ptr %2, align 8
  %201 = load i64, ptr %2, align 8
  %202 = srem i64 %201, 251
  %203 = add nsw i64 %202, 251
  %204 = srem i64 %203, 251
  %205 = trunc i64 %204 to i32
  ret i32 %205
}

; Function Attrs: noinline nounwind optnone uwtable
define internal void @grow(ptr dead_on_unwind noalias writable sret(%struct.big) align 8 %0, i32 noundef %1) #0 {
  %3 = alloca i32, align 4
  %4 = alloca i32, align 4
  %5 = alloca %struct.pair, align 8
  store i32 %1, ptr %3, align 4
  call void @llvm.memset.p0.i64(ptr align 8 %0, i8 0, i64 56, i1 false)
  store i32 0, ptr %4, align 4
  br label %6

6:                                                ; preds = %17, %2
  %7 = load i32, ptr %4, align 4
  %8 = icmp slt i32 %7, 9
  br i1 %8, label %9, label %20

9:                                                ; preds = %6
  %10 = load i32, ptr %4, align 4
  %11 = load i32, ptr %3, align 4
  %12 = mul nsw i32 %10, %11
  %13 = getelementptr inbounds nuw %struct.big, ptr %0, i32 0, i32 0
  %14 = load i32, ptr %4, align 4
  %15 = sext i32 %14 to i64
  %16 = getelementptr inbounds [9 x i32], ptr %13, i64 0, i64 %15
  store i32 %12, ptr %16, align 4
  br label %17

17:                                               ; preds = %9
  %18 = load i32, ptr %4, align 4
  %19 = add nsw i32 %18, 1
  store i32 %19, ptr %4, align 4
  br label %6, !llvm.loop !6

20:                                               ; preds = %6
  %21 = getelementptr inbounds nuw %struct.big, ptr %0, i32 0, i32 1
  %22 = load i32, ptr %3, align 4
  %23 = sext i32 %22 to i64
  %24 = load i32, ptr %3, align 4
  %25 = sub nsw i32 0, %24
  %26 = sext i32 %25 to i64
  %27 = call { i64, i64 } @make(i64 noundef %23, i64 noundef %26)
  %28 = getelementptr inbounds nuw { i64, i64 }, ptr %5, i32 0, i32 0
  %29 = extractvalue { i64, i64 } %27, 0
  store i64 %29, ptr %28, align 8
  %30 = getelementptr inbounds nuw { i64, i64 }, ptr %5, i32 0, i32 1
  %31 = extractvalue { i64, i64 } %27, 1
  store i64 %31, ptr %30, align 8
  call void @llvm.memcpy.p0.p0.i64(ptr align 8 %21, ptr align 8 %5, i64 16, i1 false)
  ret void
}

; Function Attrs: nocallback nofree nounwind willreturn memory(argmem: readwrite)
declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1

; Function Attrs: noinline nounwind optnone uwtable
define internal i64 @total(ptr noundef byval(%struct.big) align 8 %0, i32 %1) #0 {
  %3 = alloca %struct.small, align 2
  %4 = alloca i64, align 8
  %5 = alloca i32, align 4
  store i32 %1, ptr %3, align 2
  %6 = getelementptr inbounds nuw %struct.big, ptr %0, i32 0, i32 1
  %7 = getelementptr inbounds nuw %struct.pair, ptr %6, i32 0, i32 0
  %8 = load i64, ptr %7, align 8
  %9 = getelementptr inbounds nuw %struct.small, ptr %3, i32 0, i32 0
  %10 = load i8, ptr %9, align 2
  %11 = sext i8 %10 to i32
  %12 = getelementptr inbounds nuw %struct.small, ptr %3, i32 0, i32 1
  %13 = load i16, ptr %12, align 2
  %14 = sext i16 %13 to i32
  %15 = mul nsw i32 %11, %14
  %16 = sext i32 %15 to i64
  %17 = add nsw i64 %8, %16
  store i64 %17, ptr %4, align 8
  store i32 0, ptr %5, align 4
  br label %18

18:                                               ; preds = %34, %2
  %19 = load i32, ptr %5, align 4
  %20 = icmp slt i32 %19, 9
  br i1 %20, label %21, label %37

21:                                               ; preds = %18
  %22 = getelementptr inbounds nuw %struct.big, ptr %0, i32 0, i32 0
  %23 = load i32, ptr %5, align 4
  %24 = sext i32 %23 to i64
  %25 = getelementptr inbounds [9 x i32], ptr %22, i64 0, i64 %24
  %26 = load i32, ptr %25, align 4
  %27 = sext i32 %26 to i64
  %28 = load i64, ptr %4, align 8
  %29 = add nsw i64 %28, %27
  store i64 %29, ptr %4, align 8
  %30 = getelementptr inbounds nuw %struct.big, ptr %0, i32 0, i32 0
  %31 = load i32, ptr %5, align 4
  %32 = sext i32 %31 to i64
  %33 = getelementptr inbounds [9 x i32], ptr %30, i64 0, i64 %32
  store i32 0, ptr %33, align 4
  br label %34

34:                                               ; preds = %21
  %35 = load i32, ptr %5, align 4
  %36 = add nsw i32 %35, 1
  store i32 %36, ptr %5, align 4
  br label %18, !llvm.loop !8

37:                                               ; preds = %18
  %38 = load i64, ptr %4, align 8
  ret i64 %38
}

; Function Attrs: noinline nounwind optnone uwtable
define internal { i64, i64 } @swap(i64 %0, i64 %1) #0 {
  %3 = alloca %struct.pair, align 8
  %4 = alloca %struct.pair, align 8
  %5 = alloca i64, align 8
  %6 = getelementptr inbounds nuw { i64, i64 }, ptr %4, i32 0, i32 0
  store i64 %0, ptr %6, align 8
  %7 = getelementptr inbounds nuw { i64, i64 }, ptr %4, i32 0, i32 1
  store i64 %1, ptr %7, align 8
  %8 = getelementptr inbounds nuw %struct.pair, ptr %4, i32 0, i32 0
  %9 = load i64, ptr %8, align 8
  store i64 %9, ptr %5, align 8
  %10 = getelementptr inbounds nuw %struct.pair, ptr %4, i32 0, i32 1
  %11 = load i64, ptr %10, align 8
  %12 = getelementptr inbounds nuw %struct.pair, ptr %4, i32 0, i32 0
  store i64 %11, ptr %12, align 8
  %13 = load i64, ptr %5, align 8
  %14 = getelementptr inbounds nuw %struct.pair, ptr %4, i32 0, i32 1
  store i64 %13, ptr %14, align 8
  call void @llvm.memcpy.p0.p0.i64(ptr align 8 %3, ptr align 8 %4, i64 16, i1 false)
  %15 = load { i64, i64 }, ptr %3, align 8
  ret { i64, i64 } %15
}

; Function Attrs: noinline nounwind optnone uwtable
define internal { i64, i64 } @make(i64 noundef %0, i64 noundef %1) #0 {
  %3 = alloca %struct.pair, align 8
  %4 = alloca i64, align 8
  %5 = alloca i64, align 8
  store i64 %0, ptr %4, align 8
  store i64 %1, ptr %5, align 8
  %6 = getelementptr inbounds nuw %struct.pair, ptr %3, i32 0, i32 0
  %7 = load i64, ptr %4, align 8
  store i64 %7, ptr %6, align 8
  %8 = getelementptr inbounds nuw %struct.pair, ptr %3, i32 0, i32 1
  %9 = load i64, ptr %5, align 8
  store i64 %9, ptr %8, align 8
  %10 = load { i64, i64 }, ptr %3, align 8
  ret { i64, i64 } %10
}

; Function Attrs: noinline nounwind optnone uwtable
define internal { i64, i64 } @take_global(i64 %0, i64 %1) #0 {
  %3 = alloca %struct.pair, align 8
  %4 = alloca %struct.pair, align 8
  %5 = getelementptr inbounds nuw { i64, i64 }, ptr %4, i32 0, i32 0
  store i64 %0, ptr %5, align 8
  %6 = getelementptr inbounds nuw { i64, i64 }, ptr %4, i32 0, i32 1
  store i64 %1, ptr %6, align 8
  store i64 99, ptr @global_pair, align 8
  call void @llvm.memcpy.p0.p0.i64(ptr align 8 %3, ptr align 8 %4, i64 16, i1 false)
  %7 = load { i64, i64 }, ptr %3, align 8
  ret { i64, i64 } %7
}

; Function Attrs: noinline nounwind optnone uwtable
define internal i32 @pack(i32 noundef %0) #0 {
  %2 = alloca %union.mix, align 4
  %3 = alloca i32, align 4
  store i32 %0, ptr %3, align 4
  %4 = load i32, ptr %3, align 4
  store i32 %4, ptr %2, align 4
  %5 = getelementptr inbounds nuw %union.mix, ptr %2, i32 0, i32 0
  %6 = load i32, ptr %5, align 4
  ret i32 %6
}

; Function Attrs: nocallback nofree nounwind willreturn memory(argmem: write)
declare void @llvm.memset.p0.i64(ptr writeonly captures(none), i8, i64, i1 immarg) #2

attributes #0 = { noinline nounwind optnone uwtable "frame-pointer"="all" "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { nocallback nofree nounwind willreturn memory(argmem: readwrite) }
attributes #2 = { nocallback nofree nounwind willreturn memory(argmem: write) }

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
