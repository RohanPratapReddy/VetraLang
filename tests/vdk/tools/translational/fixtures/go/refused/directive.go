// expect: a compiler directive
package main

//go:noinline
func work() {}

func main() { work() }
