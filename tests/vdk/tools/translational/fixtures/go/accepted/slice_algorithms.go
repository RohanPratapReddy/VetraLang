package main

import "os"

type item struct {
	weight, value int
	name          string
}

type stack struct {
	data []int
}

func push(s stack, v int) stack {
	s.data = append(s.data, v)
	return s
}

func quick(s []int) {
	if len(s) < 2 {
		return
	}
	p := s[len(s)-1]
	i := 0
	for j := 0; j < len(s)-1; j++ {
		if s[j] < p {
			s[i], s[j] = s[j], s[i]
			i++
		}
	}
	s[i], s[len(s)-1] = s[len(s)-1], s[i]
	quick(s[:i])
	quick(s[i+1:])
}

func sieve(n int) []int {
	composite := make([]bool, n)
	primes := []int{}
	for i := 2; i < n; i++ {
		if !composite[i] {
			primes = append(primes, i)
			for j := i * i; j < n; j += i {
				composite[j] = true
			}
		}
	}
	return primes
}

func split(text string, sep byte) []string {
	parts := []string{}
	start := 0
	for i := 0; i < len(text); i++ {
		if text[i] == sep {
			parts = append(parts, text[start:i])
			start = i + 1
		}
	}
	return append(parts, text[start:])
}

func join(parts []string, sep string) string {
	out := ""
	for i, p := range parts {
		if i > 0 {
			out += sep
		}
		out += p
	}
	return out
}

func digits(n int) string {
	if n == 0 {
		return "0"
	}
	b := []byte{}
	for n > 0 {
		b = append(b, byte('0'+n%10))
		n /= 10
	}
	for i, j := 0, len(b)-1; i < j; i, j = i+1, j-1 {
		b[i], b[j] = b[j], b[i]
	}
	return string(b)
}

func check(ok bool, code int) {
	if !ok {
		os.Exit(code)
	}
}

func main() {
	s := []int{}
	x := 12345
	for i := 0; i < 5000; i++ {
		x = (x*1103515245 + 12345) % 2147483648
		s = append(s, x%100000)
	}
	quick(s)
	for i := 1; i < len(s); i++ {
		check(s[i-1] <= s[i], 1)
	}
	primes := sieve(100000)
	check(len(primes) == 9592 && primes[len(primes)-1] == 99991, 2)
	parts := split("alpha,beta,,gamma", ',')
	check(len(parts) == 4 && parts[2] == "" && parts[3] == "gamma", 3)
	check(join(parts, "+") == "alpha+beta++gamma", 4)
	check(digits(1234567) == "1234567" && digits(0) == "0", 5)
	st := stack{}
	for i := 0; i < 100; i++ {
		st = push(st, i)
	}
	check(len(st.data) == 100, 6)
	st.data = st.data[:len(st.data)-1]
	st.data[len(st.data)-1] = 1000
	check(len(st.data) == 99 && st.data[98] == 1000, 7)
	items := []item{{3, 4, "a"}, {4, 5, "b"}, {2, 3, "c"}}
	best := make([]int, 8)
	for _, it := range items {
		for w := len(best) - 1; w >= it.weight; w-- {
			if best[w-it.weight]+it.value > best[w] {
				best[w] = best[w-it.weight] + it.value
			}
		}
	}
	check(best[7] == 9, 8)
	matrix := make([][]int, 30)
	for i := range matrix {
		matrix[i] = make([]int, 30)
		for j := range matrix[i] {
			matrix[i][j] = i * j
		}
	}
	trace := 0
	for i := range matrix {
		trace += matrix[i][i]
	}
	check(trace == 8555, 9)
	matrix[len(matrix)-1] = append(matrix[len(matrix)-1], digits_length(trace))
	check(matrix[29][30] == 4, 10)
	os.Exit(0)
}

func digits_length(n int) int {
	return len(digits(n))
}
