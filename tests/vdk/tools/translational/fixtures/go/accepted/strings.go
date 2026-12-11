// constants joined, raw and escaped literals, comparisons, bytes, cuts, switches and the runes of valid and broken UTF-8
package main

import "os"

const greeting = "héllo, " + "wörld"
const raw string = `a\n"b"
c`

func check(ok bool, code int) {
	if !ok {
		os.Exit(code)
	}
}

func hash(s string) int {
	h := len(s)
	for i, r := range s {
		h = h*31 + i*7 + int(r)
		h %= 1000003
	}
	return h
}

func bytesum(s string) int {
	t := 0
	for i := 0; i < len(s); i++ {
		t = t*3 + int(s[i])
		t &= 0xffffff
	}
	return t
}

func tail(s string, n int) string {
	return s[n:]
}

func rank(s string) int {
	switch s {
	case "alpha", "beta":
		return 1
	case "":
		return 2
	case greeting:
		return 3
	}
	return 4
}

func main() {
	check(len(greeting) == 14, 1)
	check(len(raw) == 8, 2)
	var s string
	check(s == "" && len(s) == 0, 3)
	s = greeting
	check(s == greeting && s != "héllo" && "abc" < "abd" && "ab" < "abc", 4)
	a, b := "abc", "abd"
	check(a < b && b > a && a <= a && !(a >= b) && a != b, 5)
	p := "ab"
	check(p < a && a > p && a[:2] == p && a[0:0] == s[:0], 6)
	check(tail(s, 8) == "wörld", 7)
	check(s[1] == 0xc3 && s[len(s)-1] == 'd', 8)
	bad := "a\xffb\xc3z\xe0\x80\x80\xed\xa0\x80\xf4\x90\x80\x80\xf0\x9f\x98\x80\xe2\x82"
	u := "é\U0001F600\t\101\\"
	check(len(u) == 9, 9)
	words := [4]string{"alpha", "", greeting, "zz"}
	total := 0
	for i, w := range words {
		total = total*5 + rank(w) + i
	}
	words[3] = words[0][1:3]
	check(words[3] == "lp", 10)
	x, y := words[0], words[1]
	x, y = y, x
	check(x == "" && y == "alpha", 11)
	for range "héé" {
		total++
	}
	for i := range "aé€" {
		total += i * 11
	}
	r := hash(bad) + hash(greeting)*3 + hash(u)*7 + bytesum(raw) + bytesum(bad) + total + hash("")
	var folded int
	for r > 0 {
		folded = (folded*37 + r%241) % 239
		r /= 241
	}
	os.Exit(folded)
}
