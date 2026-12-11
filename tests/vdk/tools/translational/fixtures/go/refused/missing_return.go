// expect: can reach its end
package main

func f(x int) int {
	for x > 0 {
		return 1
	}
}

func main() { f(1) }
