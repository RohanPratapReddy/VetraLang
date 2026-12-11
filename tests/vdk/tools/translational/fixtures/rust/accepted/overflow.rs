fn add(a: u8, b: u8) -> u8 { a + b }
fn main() { let x = add(100, 100); let y = add(x, 100); std::process::exit(y as i32); }
