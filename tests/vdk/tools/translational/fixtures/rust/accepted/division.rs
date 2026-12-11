fn div(a: i32, b: i32) -> i32 { a / b }
fn main() { let x = div(100, 7); let y = div(x, x - 14); std::process::exit(y); }
