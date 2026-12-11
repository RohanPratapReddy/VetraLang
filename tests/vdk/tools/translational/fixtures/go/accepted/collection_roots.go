package main

import "os"

type box struct {
	title string
	rows  [][]string
	marks [3][]int
}

func check(ok bool, code int) {
	if !ok {
		os.Exit(code)
	}
}

func text(n int) string {
	out := []byte{}
	for {
		out = append(out, byte('a'+n%26))
		n /= 26
		if n == 0 {
			break
		}
	}
	return string(out)
}

func numbers(n int) []int {
	s := make([]int, 40)
	for i := range s {
		s[i] = n + i
	}
	return s
}

func pair(a string, b string, c []int) string {
	return a + "," + b + "," + text(c[39])
}

func wrap(n int) box {
	return box{
		title: "t" + text(n),
		rows:  [][]string{{"x" + text(n), text(n + 1)}, nil, {text(n+2) + "z"}},
		marks: [3][]int{numbers(n), nil, numbers(n + 100)},
	}
}

func verify(b box, n int) bool {
	return b.title == "t"+text(n) && b.rows[0][0] == "x"+text(n) && b.rows[0][1] == text(n+1) && b.rows[1] == nil &&
		b.rows[2][0] == text(n+2)+"z" && b.marks[0][39] == n+39 && b.marks[1] == nil && b.marks[2][0] == n+100
}

func chain(depth int, n int) int {
	own := numbers(n)
	name := "level" + text(depth)
	if depth > 0 {
		below := chain(depth-1, n+1)
		check(own[7] == n+7 && name == "level"+text(depth), 20)
		return below + own[1] - n
	}
	return 0
}

func main() {
	held := []box{}
	for i := 0; i < 30; i++ {
		held = append(held, wrap(i))
	}
	for round := 0; round < 400; round++ {
		at := round % 30
		check(verify(held[at], at+30*(round/30)), 1)
		held[at] = wrap(at + 30*(round/30+1))
		got := pair("p"+text(round), "q"+text(round), numbers(round))
		check(got == "p"+text(round)+",q"+text(round)+","+text(round+39), 2)
		list := []string{"a" + text(round), text(round) + "b", "c" + text(round+5)}
		check(list[0] == "a"+text(round) && list[2] == "c"+text(round+5), 3)
		list = append(list, "d"+text(round), list[0]+list[1])
		check(list[4] == "a"+text(round)+text(round)+"b", 4)
		nested := [][]int{numbers(1), numbers(2), {len(text(round)), 3}}
		check(nested[0][39] == 40 && nested[1][0] == 2 && nested[2][1] == 3, 5)
		count := 0
		for _, v := range numbers(round) {
			junk := numbers(v)
			count += junk[0] - v + 1
		}
		check(count == 40, 6)
		for i, r := range "r" + text(round) {
			spare := text(i * 1000)
			check(len(spare) > 0 && (i != 0 || r == 'r'), 7)
		}
		switch "s" + text(round) {
		case "s" + text(round+1):
			os.Exit(8)
		case "s" + text(round):
		default:
			os.Exit(9)
		}
		words := []string{text(round), ""}
		words[1] = "w" + words[0]
		words[0] += "v" + text(round)
		check(words[1] == "w"+text(round) && words[0] == text(round)+"v"+text(round), 10)
		cut := numbers(round)[10:12]
		letters := ("long " + text(round))[5:]
		other := text(round + 7)
		check(cut[0] == round+10 && letters == text(round) && other == text(round+7), 11)
	}
	check(chain(200, 5) == 200, 12)
	for at := 0; at < 30; at++ {
		check(len(held[at].title) > 1, 13)
	}
	tail := numbers(9)[40:]
	more := numbers(10)
	tail = append(tail, 1)
	check(len(tail) == 1 && more[0] == 10, 14)
	os.Exit(0)
}
