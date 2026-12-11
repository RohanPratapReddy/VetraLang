// expect: pointers and channels are not lowered
package main

type point struct{ x int }

func main() { _ = &point{} }
