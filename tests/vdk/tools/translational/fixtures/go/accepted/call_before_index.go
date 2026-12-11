// the call on the right runs before the index on the left is tested
package main

import "os"

func stop() int {
	os.Exit(7)
	return 0
}

func main() {
	var a [2]int
	i := 5
	a[i] = stop()
}
