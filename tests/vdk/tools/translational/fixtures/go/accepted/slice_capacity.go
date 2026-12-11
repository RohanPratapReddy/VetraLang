package main

import "os"

type triple struct {
	a, b, c int8
}

type wide struct {
	a, b, c int64
}

type named struct {
	s string
	v int32
}

func main() {
	h := 0
	var a []int
	var b []byte
	var c []int16
	var d []triple
	var e []wide
	var f []string
	var g []named
	var k []int32
	var l [][]int
	for i := 0; i < 9000; i++ {
		a = append(a, i)
		b = append(b, 1)
		c = append(c, 2)
		d = append(d, triple{})
		e = append(e, wide{})
		f = append(f, "s")
		g = append(g, named{})
		k = append(k, 4)
		l = append(l, nil)
		h = (h*131 + cap(a)) % 1000003
		h = (h*131 + cap(b)) % 1000003
		h = (h*131 + cap(c)) % 1000003
		h = (h*131 + cap(d)) % 1000003
		h = (h*131 + cap(e)) % 1000003
		h = (h*131 + cap(f)) % 1000003
		h = (h*131 + cap(g)) % 1000003
		h = (h*131 + cap(k)) % 1000003
		h = (h*131 + cap(l)) % 1000003
	}
	for n := 1; n < 70000; n = n*3 + 1 {
		var x []int
		x = append(x, make([]int, n)...)
		var y []byte
		y = append(y, make([]byte, n)...)
		var z []string
		z = append(z, make([]string, n)...)
		z = append(z, make([]string, n+7)...)
		h = (h*131 + cap(x)) % 1000003
		h = (h*131 + cap(y)) % 1000003
		h = (h*131 + cap(z)) % 1000003
	}
	big := make([]byte, 10000000)
	big = append(big, 1)
	h = (h*131 + cap(big)) % 1000003
	if len(a) != 9000 || a[8999] != 8999 || f[8999] != "s" {
		os.Exit(1)
	}
	// the sum of every capacity seen, folded into the status
	os.Exit(h % 251)
}
