fn total(mut v: [u16; 5]) -> u32 {
    v[0] = 900;
    let mut t = 0u32;
    let mut i = 0;
    while i < v.len() {
        t = t.wrapping_mul(31).wrapping_add(v[i] as u32);
        i += 1;
    }
    t
}

fn main() {
    let mut a = [7u16; 5];
    a[2] = 40000;
    let b = [a[2], 1, a[0], 65535, 3];
    let seen = [false, true];
    let first = total(a);
    let second = total(b);
    a = b;
    let r = first.wrapping_add(second).wrapping_add(a[0] as u32 + a[3] as u32 + seen[1] as u32);
    std::process::exit((r % 229) as i32);
}
