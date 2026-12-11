// expect: this statement is not lowered
package main

func work() {}

func main() { go work() }
