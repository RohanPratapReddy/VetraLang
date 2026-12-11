package main

func positive(x int) int {
	if x > 0 {
		return 1
	} else {
		panic("no positive value")
	}
}

func main() {
	positive(1)
	positive(0)
}
