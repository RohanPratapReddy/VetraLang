// expect: a reference parameter is not lowered
fn f(a: &[u32], i: usize) -> u32 { a[i] } fn main() {}
