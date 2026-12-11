const LIMIT: i32 = 40;
fn gcd(a: u32, b: u32) -> u32 { if b == 0 { a } else { gcd(b, a % b) } }
fn mix(h: u64, v: i64) -> u64 { h.wrapping_mul(1000003).wrapping_add(v as u64) }
fn select(k: i32) -> i32 { match k { 0 => 5, 1 | 2 => 9, -7 => -3, 100000 => 1, _ => k / 3 + (k << 2) - (-k >> 1) } }
fn unsigned(k: u32) -> u64 { match k { 0 => 1, 4294967289 => 2, _ => (k >> 3) as u64 ^ (k.wrapping_neg() / 7) as u64 } }
fn signed(a: i64, b: i64) -> i64 { if b == 0 || b == -1 { b } else { a / b * 1000 + a % b } }
fn narrow(v: i32) -> i64 { (v as i8) as i64 + 3 * (v as u8) as i64 + 7 * (v as i16) as i64 + 11 * (v as u16) as i64 + (v as u32) as i64 + (v as u64 >> 40) as i64 }
fn floats(a: f64, b: f32) -> i64 { (a as i32) as i64 + (a as u8) as i64 + (b as i16) as i64 + (b as u32) as i64 + (-a as i64) + (a * b as f64) as i64 + (b / 3.0f32) as i64 }
fn flags(a: i32, b: i32) -> i64 { let x = a < b; let y = a % 3 == 0; ((x & y) as i64) + 2 * ((x | y) as i64) + 4 * ((x ^ y) as i64) + 8 * ((!x) as i64) + 16 * ((x == y) as i64) + 32 * ((x > y) as i64) }
fn small(a: u8, b: i8) -> u64 { let (p, q) = a.overflowing_mul(37); let (r, s) = b.overflowing_sub(100); let (t, u) = b.overflowing_mul(b); p as u64 + 256 * (q as u64) + r as u64 + 1024 * (s as u64) + t as u64 + 4096 * (u as u64) }
fn wide(a: i64, b: i64) -> u64 {
    let (p, q) = a.overflowing_mul(b); let (r, s) = a.overflowing_add(b); let (t, u) = a.overflowing_sub(b);
    let (v, w) = (a as u64).overflowing_mul(b as u64); let (x, y) = (a as u64).overflowing_add(b as u64); let (z, k) = (a as u64).overflowing_sub(b as u64);
    let mut h = mix(p as u64, r); h = mix(h, t); h = mix(h, v as i64); h = mix(h, x as i64); h = mix(h, z as i64);
    mix(h, q as i64 + 2 * s as i64 + 4 * u as i64 + 8 * w as i64 + 16 * y as i64 + 32 * k as i64)
}
fn fibonacci(n: u32) -> u64 { if n < 2 { n as u64 } else { fibonacci(n - 1) + fibonacci(n - 2) } }
fn main() {
    let mut h = 7u64;
    let mut i = -20i32;
    while i < LIMIT {
        h = mix(h, select(i) as i64); h = mix(h, select(100000) as i64);
        h = mix(h, gcd(i as u32, 462) as i64);
        h = mix(h, unsigned(i as u32) as i64);
        h = mix(h, signed(h as i64, i as i64));
        h = mix(h, signed(i64::MIN, i as i64 | 1));
        h = mix(h, narrow(i.wrapping_mul(40503491)));
        h = mix(h, floats(i as f64 * 1e8 + 0.5, i as f32 * 3.5e9f32));
        h = mix(h, floats(0.0f64 / 0.0f64, -1.0f32 / 0.0f32));
        h = mix(h, flags(i, 3));
        h = mix(h, small(i as u8, i as i8) as i64);
        h = mix(h, wide(h as i64, i as i64) as i64);
        h = mix(h, wide(i64::MIN, i as i64) as i64);
        h = mix(h, wide(i as i64, -1) as i64);
        h = mix(h, wide(-1, i64::MIN) as i64);
        h = mix(h, wide(h as i64 >> 33, (i as i64) << 28) as i64);
        i += 1;
    }
    h = mix(h, fibonacci(18) as i64);
    std::process::exit((h % 251) as i32);
}
