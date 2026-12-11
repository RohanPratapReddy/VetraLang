package main

func at(s []int, i int) int {
	return s[i]
}

func main() {
	s := make([]int, 3, 10)
	_ = at(s, 2)
	_ = at(s, 3)
}
