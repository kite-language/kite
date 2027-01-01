package main

import "fmt"

type P struct{ x, y int }

func main() {
	total := 0
	for round := 0; round < 100; round++ {
		v := []P{}
		for i := 0; i < 100000; i++ {
			v = append(v, P{i, round})
		}
		for _, p := range v {
			total += p.x + p.y
		}
	}
	fmt.Println(total)
}
