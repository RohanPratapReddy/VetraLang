// expect: ERR_TRANSLATE_RUST_TYPE_UNSUPPORTED
fn f<T: Copy>(a: T) -> T { a } fn main() { f(1u8); }
