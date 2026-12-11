// expect: a constant that its type cannot represent
package main

func main() {
	var a int8 = 100
	_ = a + 200
}
