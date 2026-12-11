// break and continue inside switches, arrays passed and ranged by value, large frames, literals over several lines
package main

import "os"

const (
	a = 3
	b = a * 4
)

const c byte = b + '0'

func primes(n int) int {
	var composite [30000]bool
	count := 0
	for i := 2; i < n; i++ {
		if composite[i] {
			continue
		}
		count++
		for j := i * i; j < n; j += i {
			composite[j] = true
		}
	}
	return count
}

func depth(n int, a [100]int) int {
	if n == 0 {
		return a[99]
	}
	a[99]++
	return depth(n-1, a)
}

func change(a [3]int) int {
	a[0] += 10
	return a[0]
}

func copies() {
	x := [3]int{1, 2, 3}
	if change(x) != 11 || x[0] != 1 {
		panic("copy")
	}
	for i, v := range x {
		if i == 0 {
			x[1] = 99
		}
		if i == 1 && v != 2 {
			panic("range copy")
		}
	}
	x = [3]int{x[2], x[1], x[0]}
	if x[0] != 3 || x[1] != 99 || x[2] != 1 {
		panic("self")
	}
}

func add(x, y int) int {
	return x +
		y
}

func main() {
	copies()
	total := 0
	for i := 0; i < 20; i++ {
		switch i % 5 {
		case 0:
			continue
		case 1:
			break
		case 2, 3:
			total += 100
		default:
			if i > 10 {
				total += 1000
			}
		}
		total++
		if i == 17 {
			break
		}
	}
	for i := 0; i < 3; {
		for {
			i++
			break
		}
		total += i
	}
	x := 1
	{
		x := 2
		x++
	}
	if x := 5; x != 5 {
		panic("inner")
	}
	var empty [0]int
	var seed [100]int
	r := 'a'
	var by byte = c
	total += primes(30000) + depth(500, seed) + len(empty) + int(r) + int(by) + x
	multi := add(
		1,
		2,
	)
	list := [...]int{
		4,
		5,
	}
	total += multi + len(list) + list[
		1]
	for total > 250 {
		total -= 251
	}
	os.Exit(total)
}
