// expect: can write elements of a slice after an element was read
package main

func bump(s []int) int {
	s[0] += 10
	return 1
}

func main() {
	s := []int{1}
	_ = s[0] + bump(s)
}
