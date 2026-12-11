// expect: outside the range of a signed 64 bit integer
package main

const top = 1<<63 - 1

func main() {}
