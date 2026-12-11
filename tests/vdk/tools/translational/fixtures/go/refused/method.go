// expect: a method
package main

type point struct{ x int }

func (p point) get() int { return p.x }

func main() {}
