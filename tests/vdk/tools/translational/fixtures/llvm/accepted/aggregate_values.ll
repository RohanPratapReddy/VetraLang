; Structures and arrays as values: made, taken apart, replaced member by member, returned directly and through pointers, constants.
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

%pair = type { i64, i64 }
%odd = type <{ i8, i32, i1, i16 }>
%nest = type { i32, [3 x %pair], %odd, double }

@store = internal global %nest zeroinitializer, align 8
@maker = internal global ptr @make, align 8

define internal %pair @make(i64 %a, i64 %b) {
  %1 = insertvalue %pair undef, i64 %a, 0
  %2 = insertvalue %pair %1, i64 %b, 1
  ret %pair %2
}

define internal { i64, i64 } @swap(ptr %unused, i64 %a, i64 %b) {
  %1 = insertvalue { i64, i64 } zeroinitializer, i64 %b, 0
  %2 = insertvalue { i64, i64 } %1, i64 %a, 1
  ret { i64, i64 } %2
}

define internal [4 x i32] @four(i32 %k) {
  %1 = insertvalue [4 x i32] [i32 10, i32 20, i32 30, i32 40], i32 %k, 2
  ret [4 x i32] %1
}

define internal %nest @fixed() {
  ret %nest { i32 -5, [3 x %pair] [%pair { i64 1, i64 2 }, %pair zeroinitializer, %pair { i64 -3, i64 4 }], %odd <{ i8 7, i32 100000, i1 true, i16 -2 }>, double 2.500000e+00 }
}

define internal {} @nothing() {
  ret {} zeroinitializer
}

define internal i64 @fold(i64 %h, i64 %v) {
  %1 = mul i64 %h, 1099511628211
  %2 = xor i64 %1, %v
  ret i64 %2
}

define internal i64 @spread(i64 %h, ptr %p) {
  %n = load %nest, ptr %p, align 8
  %a = extractvalue %nest %n, 0
  %b = extractvalue %nest %n, 1, 0, 0
  %c = extractvalue %nest %n, 1, 0, 1
  %d = extractvalue %nest %n, 1, 2, 0
  %e = extractvalue %nest %n, 1, 2
  %f = extractvalue %pair %e, 1
  %g = extractvalue %nest %n, 2, 0
  %i = extractvalue %nest %n, 2, 1
  %j = extractvalue %nest %n, 2, 2
  %k = extractvalue %nest %n, 2, 3
  %l = extractvalue %nest %n, 3
  %m = extractvalue %nest %n, 1, 1, 1
  %w1 = sext i32 %a to i64
  %w2 = zext i8 %g to i64
  %w3 = sext i32 %i to i64
  %w4 = zext i1 %j to i64
  %w5 = sext i16 %k to i64
  %w6 = bitcast double %l to i64
  %h1 = call i64 @fold(i64 %h, i64 %w1)
  %h2 = call i64 @fold(i64 %h1, i64 %b)
  %h3 = call i64 @fold(i64 %h2, i64 %c)
  %h4 = call i64 @fold(i64 %h3, i64 %d)
  %h5 = call i64 @fold(i64 %h4, i64 %f)
  %h6 = call i64 @fold(i64 %h5, i64 %w2)
  %h7 = call i64 @fold(i64 %h6, i64 %w3)
  %h8 = call i64 @fold(i64 %h7, i64 %w4)
  %h9 = call i64 @fold(i64 %h8, i64 %w5)
  %h10 = call i64 @fold(i64 %h9, i64 %w6)
  %h11 = call i64 @fold(i64 %h10, i64 %m)
  ret i64 %h11
}

define i32 @main() {
entry:
  br label %loop

loop:
  %i = phi i64 [ 0, %entry ], [ %next, %loop ]
  %h = phi i64 [ -3750763034362895579, %entry ], [ %h9, %loop ]
  %p = call %pair @make(i64 %i, i64 %h)
  %f = load ptr, ptr @maker, align 8
  %q = call %pair %f(i64 %h, i64 7)
  %s = call { i64, i64 } @swap(ptr null, i64 %i, i64 99)
  %arr = call [4 x i32] @four(i32 5)
  %none = call {} @nothing()
  %whole = call %nest @fixed()
  %changed = insertvalue %nest %whole, %pair %p, 1, 1
  store %nest %changed, ptr @store, align 8
  %again = insertvalue %nest %changed, %pair %q, 1, 1
  %j = extractvalue %nest %again, 1, 1, 0
  %old = extractvalue %nest %changed, 1, 1, 0
  %h1 = call i64 @spread(i64 %h, ptr @store)
  store %nest %again, ptr @store, align 8
  %h2 = call i64 @spread(i64 %h1, ptr @store)
  %h3 = call i64 @fold(i64 %h2, i64 %j)
  %h4 = call i64 @fold(i64 %h3, i64 %old)
  %s0 = extractvalue { i64, i64 } %s, 0
  %s1 = extractvalue { i64, i64 } %s, 1
  %h5 = call i64 @fold(i64 %h4, i64 %s0)
  %h6 = call i64 @fold(i64 %h5, i64 %s1)
  %e2 = extractvalue [4 x i32] %arr, 2
  %e3 = extractvalue [4 x i32] %arr, 3
  %x2 = sext i32 %e2 to i64
  %x3 = sext i32 %e3 to i64
  %h7 = call i64 @fold(i64 %h6, i64 %x2)
  %h8 = call i64 @fold(i64 %h7, i64 %x3)
  %pa = extractvalue %pair %p, 0
  %h9 = call i64 @fold(i64 %h8, i64 %pa)
  %next = add i64 %i, 1
  %more = icmp ult i64 %next, 50
  br i1 %more, label %loop, label %done

done:
  %m = urem i64 %h9, 251
  %r = trunc i64 %m to i32
  ret i32 %r
}
