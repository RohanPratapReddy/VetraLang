// narrow types wrap, division by minus one, shifts past the width, constants, switches and loops
package main

import "os"

const (
	limit      = 10
	mask uint8 = 0x0f
	big        = 1 << 40
	letter     = 'A'
)

func check(ok bool, code int) {
	if !ok {
		os.Exit(code)
	}
}

func fib(n int) int {
	if n < 2 {
		return n
	}
	return fib(n-1) + fib(n-2)
}

func sum(a [limit]int) int {
	total := 0
	for _, v := range a {
		total += v
	}
	a[0] = 1000
	return total
}

func classify(x int) int {
	switch {
	case x < 0:
		return 1
	default:
		return 3
	case x == 0:
		return 2
	}
}

func pick(x uint8) int {
	r := 0
	switch y := x & mask; y {
	case 1, 2:
		r = 10
	case 3:
		r = 20
		break
	default:
		r = 30
	}
	return r
}

func forever(n int) int {
	i := 0
	for {
		if i == n {
			return i * 2
		}
		i++
	}
}

func main() {
	var a [limit]int
	for i := range limit {
		a[i] = i * i
	}
	check(sum(a) == 285, 1)
	check(a[0] == 0, 2)
	check(fib(15) == 610, 3)
	var x int8 = 100
	x += 100
	check(x == -56, 4)
	y := int8(-128)
	m := int8(-1)
	check(y/m == -128, 5)
	check(y%m == 0, 6)
	var u uint8 = 200
	u += 100
	check(u == 44, 7)
	check(^u == 211, 8)
	check(u&^mask == 32, 9)
	n := 70
	var s int32 = -8
	check(s>>n == -1, 10)
	check(s<<n == 0, 11)
	check(u>>n == 0, 12)
	n = 2
	check(s>>n == -2, 13)
	check(u<<n == 176, 14)
	check(-7/2 == -3, 15)
	q, r := -7, 2
	check(q/r == -3 && q%r == -1, 16)
	check(big>>38 == 4, 17)
	check(letter+1 == 'B', 18)
	check(classify(-5) == 1 && classify(0) == 2 && classify(9) == 3, 19)
	check(pick(0x11) == 10 && pick(3) == 20 && pick(9) == 30, 20)
	check(forever(21) == 42, 21)
	b := [...]int{5, 6, 7}
	c := b
	c[0] = 50
	check(b[0] == 5 && c[0] == 50 && len(b) == 3, 22)
	b, c = c, b
	check(b[0] == 50 && c[0] == 5, 23)
	grid := [3][4]uint16{{1, 2}, {3}}
	grid[2][3] = 65535
	grid[2][3]++
	check(grid[0][1] == 2 && grid[1][0] == 3 && grid[2][3] == 0, 24)
	i, j := 0, 1
	i, j = j, i
	check(i == 1 && j == 0, 25)
	k := 0
	for p := 0; p < 100; p += 3 {
		if p%2 == 0 {
			continue
		}
		if p > 50 {
			break
		}
		k += p
	}
	check(k == 3+9+15+21+27+33+39+45, 26)
	flags := [4]bool{true, false}
	count := 0
	for idx := range flags {
		if flags[idx] || count > 10 {
			count++
		}
	}
	check(count == 1, 27)
	var w uint64 = 1
	for range 63 {
		w <<= 1
	}
	check(w>>63 == 1 && int64(w) < 0, 28)
	for _, v := range [3]int{1, 2, 3} {
		count += v
	}
	check(count == 7, 29)
	zz := int64(-5)
	check(uint32(zz) == 4294967291, 30)
	eq := count == 7
	ne := !eq
	check(eq != ne, 31)
	os.Exit(100)
}
