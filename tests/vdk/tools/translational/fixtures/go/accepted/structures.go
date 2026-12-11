// structures nested with arrays and strings, passed, returned and ranged over by value
package main

import "os"

const size = 4

type point struct {
	x, y int
}

type (
	shape struct {
		name    string
		corners [size]point
		used    uint8
		closed  bool
		weight  int16
	}
	empty struct{}
)

func check(ok bool, code int) {
	if !ok {
		os.Exit(code)
	}
}

func add(a, b point) point {
	a.x += b.x
	a.y += b.y
	return a
}

func build(name string, n int) shape {
	s := shape{name: name, closed: n > 2}
	for i := 0; i < n && i < size; i++ {
		s.corners[i] = point{i * 3, -i}
		s.used++
	}
	s.weight = int16(n * 20000)
	return s
}

func total(s shape) point {
	var sum point
	for _, c := range s.corners {
		sum = add(sum, c)
	}
	s.corners[0].x = 1000
	return sum
}

func cells() [3]point {
	return [3]point{{1, 2}, {y: 5}, {}}
}

func fact(n int) point {
	if n == 0 {
		return point{1, 0}
	}
	p := fact(n - 1)
	return point{x: p.x * n, y: p.y + n}
}

func main() {
	s := build("tri", 3)
	check(s.name == "tri" && s.used == 3 && s.closed && s.weight == -5536, 1)
	t := total(s)
	check(t.x == 9 && t.y == -3 && s.corners[0].x == 0, 2)
	u := s
	u.corners[2].x = 77
	u.name = "copy"
	check(s.corners[2].x == 6 && s.name == "tri" && u.corners[2].x == 77, 3)
	c := cells()
	check(c[0].x == 1 && c[0].y == 2 && c[1].x == 0 && c[1].y == 5 && c[2].y == 0, 4)
	c[0], c[1] = c[1], c[0]
	check(c[0].y == 5 && c[1].y == 2, 5)
	p := point{1, 2}
	p = point{p.y, p.x}
	check(p.x == 2 && p.y == 1, 6)
	p = add(p, add(p, p))
	check(p.x == 6 && p.y == 3, 7)
	check(add(point{x: 1}, point{y: 1}).y == 1, 8)
	f := fact(5)
	check(f.x == 120 && f.y == 15, 9)
	var all [5]shape
	for i := range all {
		all[i] = build("n", i)
		all[i].corners[3].y += i
	}
	sum := 0
	for _, v := range all {
		sum = sum*3 + int(v.used) + v.corners[3].y + total(v).x
	}
	var e empty
	_ = e
	if q := (point{3, 4}); q.x < q.y {
		sum += cells()[0].y
	}
	for _, q := range [2]point{{5, 5}, {6, 6}} {
		sum += q.x
	}
	var w point
	w.x = 1
	os.Exit(sum % 251)
}
