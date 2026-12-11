; every atomic update on 32 and 64 bit integers, atomic loads and stores, compare and exchange, an exchange of pointers and a fence
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

@small = global i32 100, align 4
@wide = global i64 1000, align 8
@first = global i32 7, align 4
@second = global i32 9, align 4
@current = global ptr @first, align 8

define i64 @mix(i64 %h, i64 %v) {
  %a = mul i64 %h, 131
  %b = add i64 %a, %v
  %c = urem i64 %b, 1000000007
  ret i64 %c
}

define i64 @narrow(i32 %by, i64 %h0) {
  %a = atomicrmw add ptr @small, i32 %by seq_cst, align 4
  %b = atomicrmw sub ptr @small, i32 7 monotonic, align 4
  %c = atomicrmw and ptr @small, i32 -13 acquire, align 4
  %d = atomicrmw or ptr @small, i32 4097 release, align 4
  %e = atomicrmw xor ptr @small, i32 255 acq_rel, align 4
  %f = atomicrmw nand ptr @small, i32 60 seq_cst, align 4
  %g = atomicrmw max ptr @small, i32 5 seq_cst, align 4
  %h = atomicrmw min ptr @small, i32 -50 seq_cst, align 4
  %i = atomicrmw umax ptr @small, i32 3 seq_cst, align 4
  %j = atomicrmw umin ptr @small, i32 77 syncscope("singlethread") seq_cst, align 4
  %k = atomicrmw xchg ptr @small, i32 -3 seq_cst, align 4
  %l = load atomic i32, ptr @small seq_cst, align 4
  store atomic i32 41, ptr @small release, align 4
  fence seq_cst
  %p1 = cmpxchg ptr @small, i32 41, i32 -9 seq_cst seq_cst, align 4
  %p2 = cmpxchg weak ptr @small, i32 41, i32 12 acq_rel monotonic, align 4
  %o1 = extractvalue { i32, i1 } %p1, 0
  %s1 = extractvalue { i32, i1 } %p1, 1
  %o2 = extractvalue { i32, i1 } %p2, 0
  %s2 = extractvalue { i32, i1 } %p2, 1
  %m = load atomic i32, ptr @small acquire, align 4
  %za = zext i32 %a to i64
  %h1 = call i64 @mix(i64 %h0, i64 %za)
  %zb = zext i32 %b to i64
  %h2 = call i64 @mix(i64 %h1, i64 %zb)
  %zc = zext i32 %c to i64
  %h3 = call i64 @mix(i64 %h2, i64 %zc)
  %zd = zext i32 %d to i64
  %h4 = call i64 @mix(i64 %h3, i64 %zd)
  %ze = zext i32 %e to i64
  %h5 = call i64 @mix(i64 %h4, i64 %ze)
  %zf = zext i32 %f to i64
  %h6 = call i64 @mix(i64 %h5, i64 %zf)
  %zg = zext i32 %g to i64
  %h7 = call i64 @mix(i64 %h6, i64 %zg)
  %zh = zext i32 %h to i64
  %h8 = call i64 @mix(i64 %h7, i64 %zh)
  %zi = zext i32 %i to i64
  %h9 = call i64 @mix(i64 %h8, i64 %zi)
  %zj = zext i32 %j to i64
  %h10 = call i64 @mix(i64 %h9, i64 %zj)
  %zk = zext i32 %k to i64
  %h11 = call i64 @mix(i64 %h10, i64 %zk)
  %zl = zext i32 %l to i64
  %h12 = call i64 @mix(i64 %h11, i64 %zl)
  %zo1 = zext i32 %o1 to i64
  %h13 = call i64 @mix(i64 %h12, i64 %zo1)
  %zs1 = zext i1 %s1 to i64
  %h14 = call i64 @mix(i64 %h13, i64 %zs1)
  %zo2 = zext i32 %o2 to i64
  %h15 = call i64 @mix(i64 %h14, i64 %zo2)
  %zs2 = zext i1 %s2 to i64
  %h16 = call i64 @mix(i64 %h15, i64 %zs2)
  %zm = zext i32 %m to i64
  %h17 = call i64 @mix(i64 %h16, i64 %zm)
  ret i64 %h17
}

define i64 @broad(i64 %by, i64 %h0) {
  %a = atomicrmw add ptr @wide, i64 %by seq_cst, align 8
  %b = atomicrmw sub ptr @wide, i64 5000 seq_cst, align 8
  %c = atomicrmw nand ptr @wide, i64 987654321 seq_cst, align 8
  %d = atomicrmw max ptr @wide, i64 -4 seq_cst, align 8
  %e = atomicrmw umin ptr @wide, i64 -4 seq_cst, align 8
  %f = atomicrmw min ptr @wide, i64 -900 seq_cst, align 8
  %g = atomicrmw umax ptr @wide, i64 12 seq_cst, align 8
  %p = cmpxchg ptr @wide, i64 -900, i64 4242424242 seq_cst acquire, align 8
  %o = extractvalue { i64, i1 } %p, 0
  %s = extractvalue { i64, i1 } %p, 1
  %i = load atomic i64, ptr @wide seq_cst, align 8
  store atomic i64 -77, ptr @wide seq_cst, align 8
  %j = load atomic i64, ptr @wide monotonic, align 8
  %h1 = call i64 @mix(i64 %h0, i64 %a)
  %h2 = call i64 @mix(i64 %h1, i64 %b)
  %h3 = call i64 @mix(i64 %h2, i64 %c)
  %h4 = call i64 @mix(i64 %h3, i64 %d)
  %h5 = call i64 @mix(i64 %h4, i64 %e)
  %h6 = call i64 @mix(i64 %h5, i64 %f)
  %h7 = call i64 @mix(i64 %h6, i64 %g)
  %h8 = call i64 @mix(i64 %h7, i64 %o)
  %zs = zext i1 %s to i64
  %h9 = call i64 @mix(i64 %h8, i64 %zs)
  %h10 = call i64 @mix(i64 %h9, i64 %i)
  %h11 = call i64 @mix(i64 %h10, i64 %j)
  ret i64 %h11
}

define i32 @main() {
entry:
  br label %loop

loop:
  %n = phi i32 [ 0, %entry ], [ %next, %loop ]
  %h = phi i64 [ 1, %entry ], [ %h2, %loop ]
  %by = mul i32 %n, -1640531535
  %h1 = call i64 @narrow(i32 %by, i64 %h)
  %wby = sext i32 %by to i64
  %h2 = call i64 @broad(i64 %wby, i64 %h1)
  %next = add i32 %n, 1
  %more = icmp ult i32 %next, 40
  br i1 %more, label %loop, label %out

out:
  %old = atomicrmw xchg ptr @current, ptr @second seq_cst, align 8
  %now = load atomic ptr, ptr @current seq_cst, align 8
  %x = load i32, ptr %old, align 4
  %y = load i32, ptr %now, align 4
  %q = cmpxchg ptr @current, ptr %now, ptr %old seq_cst seq_cst, align 8
  %ok = extractvalue { ptr, i1 } %q, 1
  %okw = zext i1 %ok to i32
  %back = load ptr, ptr @current, align 8
  %z = load i32, ptr %back, align 4
  %t0 = mul i32 %x, 100
  %t1 = add i32 %t0, %y
  %t2 = mul i32 %t1, 10
  %t3 = add i32 %t2, %z
  %t4 = add i32 %t3, %okw
  %wt = zext i32 %t4 to i64
  %all = call i64 @mix(i64 %h2, i64 %wt)
  %r = urem i64 %all, 251
  %rr = trunc i64 %r to i32
  ret i32 %rr
}
