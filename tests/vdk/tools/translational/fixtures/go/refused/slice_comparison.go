// expect: a slice can only be compared with nil
package main

func main() {
	s := []int{1}
	_ = s == s
}
