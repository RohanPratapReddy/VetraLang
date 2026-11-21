# oracle_traits.awk : scalar type trait matrix (codes bool 0, i8 1, i16 2, i32 3, i64 4, u8 5, u16 6, u32 7, u64 8, f32 9, f64 10) written from the rules of std-generic-programming-library 2.2 to 2.6.
function w(t) { return (t == 0 || t == 1 || t == 5) ? 8 : (t == 2 || t == 6) ? 16 : (t == 3 || t == 7 || t == 9) ? 32 : 64 }
function isint(t) { return t <= 8 }
function issigned_int(t) { return t >= 1 && t <= 4 }
function isuns_int(t) { return t >= 5 && t <= 8 }
function lossless(f, t) {
    if (f == t) return 1
    if (f == 0) return (t >= 1 && t <= 8) ? 1 : 0
    if (t == 0) return 0
    if (t == 9) return (isint(f) && w(f) <= 16) ? 1 : 0
    if (t == 10) return ((isint(f) && w(f) <= 32) || f == 9) ? 1 : 0
    if (f >= 9) return 0
    if (issigned_int(f) && issigned_int(t)) return w(t) >= w(f)
    if (isuns_int(f) && isuns_int(t)) return w(t) >= w(f)
    if (isuns_int(f) && issigned_int(t)) return w(t) > w(f)
    return 0
}
BEGIN {
    for (t = 0; t <= 10; t++) {
        sz = w(t) / 8
        ms = issigned_int(t) ? t : isuns_int(t) ? t - 4 : "n"
        mu = isuns_int(t) ? t : issigned_int(t) ? t + 4 : "n"
        printf("type %d size %d signed %d unsigned %d integral %d float %d make_signed %s make_unsigned %s\n", t, sz, (issigned_int(t) || t >= 9), (t == 0 || isuns_int(t)), isint(t), t >= 9, ms, mu)
    }
    for (f = 0; f <= 10; f++) { r = ""; for (t = 0; t <= 10; t++) r = r lossless(f, t); printf("lossless %d %s\n", f, r) }
}
