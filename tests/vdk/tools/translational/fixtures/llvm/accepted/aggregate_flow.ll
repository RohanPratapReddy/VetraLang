; aggregate parameters, selections and merges: merges that exchange two values on each turn of a loop, an argument that is changed by the
; callee, and a call through a pointer
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

%pair = type { i64, i32 }

@through = internal global ptr @weigh

define internal i64 @weigh(%pair %p, [3 x i16] %q) {
  %a = extractvalue %pair %p, 0
  %b = extractvalue %pair %p, 1
  %w = sext i32 %b to i64
  %c = extractvalue [3 x i16] %q, 2
  %x = sext i16 %c to i64
  %m = mul i64 %a, 3
  %s = add i64 %m, %w
  %t = add i64 %s, %x
  ret i64 %t
}

define internal %pair @bumped(%pair %p) {
  %a = extractvalue %pair %p, 0
  %n = add i64 %a, 11
  %r = insertvalue %pair %p, i64 %n, 0
  ret %pair %r
}

define i32 @main() {
entry:
  br label %head

head:
  %i = phi i32 [ 0, %entry ], [ %next, %head ]
  %first = phi %pair [ { i64 1, i32 2 }, %entry ], [ %second, %head ]
  %second = phi %pair [ { i64 30, i32 -4 }, %entry ], [ %changed, %head ]
  %sum = phi i64 [ 0, %entry ], [ %total, %head ]
  %changed = call %pair @bumped(%pair %first)
  %odd = and i32 %i, 1
  %isodd = icmp eq i32 %odd, 1
  %picked = select i1 %isodd, %pair %first, %pair %changed
  %where = load ptr, ptr @through
  %one = call i64 %where(%pair %picked, [3 x i16] [i16 5, i16 6, i16 -7])
  %two = call i64 @weigh(%pair %second, [3 x i16] zeroinitializer)
  %part = mul i64 %sum, 31
  %more = add i64 %part, %one
  %total = add i64 %more, %two
  %next = add i32 %i, 1
  %again = icmp slt i32 %next, 9
  br i1 %again, label %head, label %done

done:
  %kept = extractvalue %pair %first, 0
  %other = extractvalue %pair %second, 0
  %k = add i64 %kept, %other
  %all = add i64 %total, %k
  %low = urem i64 %all, 251
  %out = trunc i64 %low to i32
  ret i32 %out
}
