; expect: ERR_LLVM_ATOMIC_UNSUPPORTED
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

@g = global float 0.000000e+00
define float @f() {
  %r = atomicrmw fadd ptr @g, float 1.000000e+00 seq_cst
  ret float %r
}
