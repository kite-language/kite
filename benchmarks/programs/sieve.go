package main

import "fmt"

func main() {
	n := 20000000
	v := []int{}
	for i := 0; i < n; i++ {
		v = append(v, 0)
	}
	count := 0
	for i := 2; i < n; i++ {
		if v[i] == 0 {
			count++
			for j := i * i; j < n; j += i {
				v[j] = 1
			}
		}
	}
	fmt.Println(count)
}
