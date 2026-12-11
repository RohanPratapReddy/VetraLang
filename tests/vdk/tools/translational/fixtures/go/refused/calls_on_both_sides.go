// expect: calls on both sides of an assignment
package main

func at() int { return 0 }

func main() {
	var a [2]int
	a[at()] = at()
}
