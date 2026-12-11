package main

import "os"

type node struct {
	data []int
	text []byte
}

func check(ok bool, code int) {
	if !ok {
		os.Exit(code)
	}
}

func make_node(i int) node {
	d := make([]int, i%700+1)
	for k := range d {
		d[k] = i + k
	}
	return node{d, make([]byte, i%5000)}
}

func verify(n node, i int) bool {
	if len(n.data) != i%700+1 || len(n.text) != i%5000 {
		return false
	}
	for k, v := range n.data {
		if v != i+k {
			return false
		}
	}
	for _, b := range n.text {
		if b != 0 {
			return false
		}
	}
	return true
}

func scribble(n node) {
	for k := range n.text {
		n.text[k] = 255
	}
}

func main() {
	ring := make([]node, 32)
	owner := make([]int, 32)
	for i := range ring {
		ring[i] = make_node(i)
		owner[i] = i
	}
	whole := make([]int, 100000)
	whole[99998] = 7
	cut := whole[99990:]
	whole = nil
	for i := 32; i < 6000; i++ {
		at := (i * 31) % 32
		check(verify(ring[at], owner[at]), 1)
		scribble(ring[at])
		ring[at] = make_node(i)
		owner[at] = i
	}
	for r := 0; r < 120; r++ {
		huge := make([]byte, 20000000+r*4096)
		check(huge[len(huge)-1] == 0 && huge[12345] == 0, 2)
		huge[len(huge)-1] = 1
		huge[12345] = 1
	}
	for i := range ring {
		check(verify(ring[i], owner[i]), 3)
	}
	check(len(cut) == 10 && cut[8] == 7 && whole == nil, 4)
	os.Exit(0)
}
