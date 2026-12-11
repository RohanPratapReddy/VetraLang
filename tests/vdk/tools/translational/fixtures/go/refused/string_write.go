// expect: an assignment into a string
package main

func main() {
	s := "ab"
	s[0] = 1
	_ = s
}
