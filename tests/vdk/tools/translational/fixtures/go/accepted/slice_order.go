package main

import "os"

type holder struct {
	list []int
	name string
}

func bump(s []int) int {
	s[0] += 10
	return 1
}

func check(ok bool, code int) {
	if !ok {
		os.Exit(code)
	}
}

func rename(h []holder) string {
	h[0].name = "later"
	return "zz"
}

func main() {
	s := []int{1, 2, 3}
	s[0] = bump(s)
	check(s[0] == 1, 1)
	s[0] += bump(s)
	check(s[0] == 12, 2)
	s[1] = s[0] + 1
	t := bump(s) + s[0]
	check(t == 23, 3)
	u := bump(s) + bump(s)
	check(u == 2 && s[0] == 42, 4)
	if v := s[0]; v == 42 && bump(s) == 1 {
		check(s[0] == 52, 5)
	}
	h := []holder{{s, "first"}}
	switch h[0].name {
	case rename(h):
		os.Exit(6)
	case "first":
	default:
		os.Exit(7)
	}
	check(h[0].name == "later", 8)
	for _, x := range s {
		s[2] = 500
		if x == 3 {
			os.Exit(9)
		}
	}
	one := bump(s)
	w := append(h[0].list, one)
	check(len(w) == 4 && w[0] == 62, 10)
	index := []int{2, 0}
	s[index[1]] = len(index)
	check(s[0] == 2, 11)
	i := 0
	i, s[i] = 1, 9
	check(i == 1 && s[0] == 9, 12)
	old := s
	s, s[0] = []int{7}, 100
	check(s[0] == 7 && old[0] == 100, 13)
	os.Exit(0)
}
