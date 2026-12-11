// expect: ERR_TRANSLATE_RUST_STD_ITEM_UNMAPPED
fn f(a: u32) -> u32 { a.rotate_left(3) } fn main() {}
