// expect: ERR_TRANSLATE_RUST
struct S { a: u32 } fn f(a: u32) -> u32 { let s = S { a }; s.a } fn main() {}
