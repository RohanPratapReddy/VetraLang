// expect: needs parentheses
package main

type point struct{ x int }

func main() {
	v := point{}
	if v.x == point{}.x {
	}
}
