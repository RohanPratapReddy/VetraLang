// expect: a field that the structure does not have
package main

type point struct{ x int }

func main() {
	var v point
	v.z = 1
	_ = v
}
