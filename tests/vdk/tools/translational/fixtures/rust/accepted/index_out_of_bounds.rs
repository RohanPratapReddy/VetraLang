fn pick(v: [u32; 4], i: usize) -> u32 {
    v[i]
}

fn main() {
    let v = [1u32, 2, 3, 4];
    let mut i = 0;
    while i < 6 {
        pick(v, i);
        i += 1;
    }
    std::process::exit(0);
}
