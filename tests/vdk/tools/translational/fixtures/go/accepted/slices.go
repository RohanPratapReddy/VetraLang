package main

import "os"

type pair struct {
	name  string
	count int
}

type bag struct {
	items []int
	label string
}

func fill(s []int) {
	for i := range s {
		s[i] = i * 3
	}
}

func grow(s []int, n int) []int {
	for i := 0; i < n; i++ {
		s = append(s, i)
	}
	return s
}

func sum(s []int) int {
	t := 0
	for _, v := range s {
		t += v
	}
	return t
}

func nothing() []int {
	return nil
}

func with(b bag, v int) bag {
	b.items = append(b.items, v)
	return b
}

func check(ok bool, code int) {
	if !ok {
		os.Exit(code)
	}
}

func main() {
	var s []int
	check(s == nil && len(s) == 0 && cap(s) == 0, 1)
	s = append(s)
	check(s == nil, 2)
	s = append(s, []int{}...)
	check(s == nil, 3)
	e := []int{}
	check(e != nil && len(e) == 0, 4)
	m := make([]int, 0)
	check(m != nil && cap(m) == 0, 5)
	check(nothing() == nil, 6)
	check(nil == s[0:0], 7)
	check(e[0:0] != nil, 8)

	a := make([]int, 5, 9)
	check(len(a) == 5 && cap(a) == 9 && sum(a) == 0, 9)
	fill(a)
	check(sum(a) == 30, 10)
	b := a[1:3]
	check(len(b) == 2 && cap(b) == 8 && b[0] == 3 && b[1] == 6, 11)
	b[0] = 100
	check(a[1] == 100, 12)
	c := append(b, 7)
	check(a[3] == 7 && len(c) == 3, 13)
	d := a[1:3:3]
	check(cap(d) == 2, 14)
	f := append(d, 8)
	f[0] = 55
	check(a[1] == 100 && f[0] == 55 && f[2] == 8, 15)
	g := a[:0]
	check(len(g) == 0 && cap(g) == 9 && g != nil, 16)
	h := a[4:]
	check(len(h) == 1 && cap(h) == 5, 17)
	i := a[5:]
	check(len(i) == 0 && cap(i) == 4 && i != nil, 18)
	j := a[:cap(a)]
	check(len(j) == 9 && j[8] == 0, 19)

	big := grow(nil, 2000)
	check(len(big) == 2000 && sum(big) == 1999000, 20)
	n := copy(big, []int{9, 9, 9})
	check(n == 3 && big[2] == 9 && big[3] == 3, 21)
	n = copy(big[1:], big)
	check(n == 1999 && big[1] == 9 && big[4] == 3 && big[1999] == 1998, 22)
	n = copy(big, big[2:])
	check(n == 1998 && big[0] == 9 && big[2] == 3, 23)
	small := []int{1, 2, 3, 4, 5}
	small = append(small[:1], small[2:]...)
	check(len(small) == 4 && small[1] == 3 && small[3] == 5 && cap(small) == 5, 24)
	small = append(small, small...)
	check(len(small) == 8 && small[4] == 1 && small[7] == 5, 25)
	tail := append(small[:2], small[0:]...)
	check(len(tail) == 10 && tail[2] == 1 && tail[3] == 3 && tail[9] == 5, 26)

	ps := []pair{{"a", 1}, {name: "b"}}
	ps = append(ps, pair{"c", 3}, ps[0])
	ps[1].count += 5
	ps[1].count++
	check(len(ps) == 4 && ps[1].count == 6 && ps[3].name == "a" && ps[2].count == 3, 27)
	q := ps[0]
	q.count = 99
	check(ps[0].count == 1, 28)
	ps[0], ps[2] = ps[2], ps[0]
	check(ps[0].name == "c" && ps[2].name == "a", 29)
	for k, p := range ps {
		ps[k].count = p.count + 10
	}
	check(ps[0].count == 13 && ps[3].count == 11, 30)

	grid := [][]int{{1, 2}, {3}, nil}
	grid[2] = append(grid[2], 4, 5, 6)
	grid[1][0] += 30
	check(len(grid) == 3 && grid[1][0] == 33 && grid[2][2] == 6 && len(grid[0][1:]) == 1, 31)
	rows := make([][]byte, 3)
	check(rows[2] == nil, 32)
	rows[0] = []byte("hello")
	rows[1] = append(rows[1], "world"...)
	check(string(rows[0]) == "hello" && string(rows[1]) == "world", 33)
	rows[0][0] = 'j'
	check(string(rows[0][:2]) == "je", 34)
	text := "abc"
	bytes := []byte(text)
	bytes[0] = 'z'
	check(text == "abc" && string(bytes) == "zbc", 35)
	made := string(bytes)
	bytes[1] = 'q'
	check(made == "zbc", 36)
	k := copy(bytes, "xy")
	check(k == 2 && string(bytes) == "xyc", 37)
	check(len([]byte("")) == 0 && []byte("") != nil && []byte(nil) == nil, 38)

	one := bag{label: "one"}
	two := with(one, 5)
	check(one.items == nil && len(two.items) == 1 && two.items[0] == 5, 39)
	arr := [3][]int{}
	arr[1] = append(arr[1], 2)
	other := arr
	other[1][0] = 8
	check(arr[1][0] == 8, 40)

	joined := ""
	for i := 0; i < 50; i++ {
		joined += "ab"
	}
	joined = joined + "!" + text
	check(len(joined) == 104 && joined[99] == 'b' && joined[100] == '!' && joined[101:] == "abc", 41)
	check(text+"" == "abc" && ""+text == "abc", 42)
	words := []string{"x", "y"}
	words = append(words, words[0]+words[1])
	check(words[2] == "xy", 43)
	switch words[2] {
	case "xy":
	default:
		os.Exit(44)
	}
	before := a
	a = nil
	check(len(before) == 5 && a == nil, 45)
	x, y := []int{1}, []int{2, 3}
	x, y = y, x
	check(len(x) == 2 && len(y) == 1, 46)
	counted := 0
	for range []string{"a", "b", "c"} {
		counted++
	}
	r := []int{1, 2}
	for _, v := range r {
		r = append(r, v)
	}
	check(counted == 3 && len(r) == 4 && r[3] == 2, 47)
	r[len(r)-1] = 77
	r[0] = r[1] + r[3]
	check(r[0] == 79, 48)
	var u8 uint8 = 3
	check(r[u8] == 77, 49)
	r[len(r)-1] = len(r)
	r = r[:len(r)-1]
	r[len(r)-1], r = 6, append(r, 1)
	check(len(r) == 4 && r[2] == 6, 50)
	os.Exit(0)
}
