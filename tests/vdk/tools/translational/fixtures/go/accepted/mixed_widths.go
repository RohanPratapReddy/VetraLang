// five thousand rounds that mix every integer width, shifts by variable counts, division and truth values
package main

import "os"

func mix(seed uint64, n int) uint64 {
	h := seed
	var a [16]uint8
	var b [8]int16
	for i := 0; i < n; i++ {
		x := int32(h)
		y := int16(h >> 17)
		z := int8(h >> 33)
		u := uint16(h >> 5)
		x *= 31
		y -= 12345
		z *= z
		u += 65530
		if y != 0 {
			x /= int32(y)
			x %= 1000
		}
		if z != 0 {
			y /= int16(z)
		}
		a[h%16] ^= uint8(u)
		b[uint(i)%8] += y
		k := int(h % 80)
		h = h*1099511628211 + uint64(x) ^ uint64(y)<<k ^ uint64(int64(z)>>(k%11)) ^ uint64(u)>>k
		h += uint64(a[(i*7)%16]) + uint64(b[i&7])
		s := uint8(h)
		s <<= h % 11
		t := int8(h >> 8)
		t >>= h % 13
		h ^= uint64(s)<<8 | uint64(uint8(t))
		if x < int32(y) && z > -3 || u >= 40000 != (t < 0) {
			h++
		} else if !(x == 0) {
			h--
		}
		h = -h
	}
	return h
}

func main() {
	r := mix(7347990519673328018, 5000)
	var code int
	for r > 0 {
		code = (code*31 + int(r%251)) % 211
		r /= 251
	}
	os.Exit(code)
}
