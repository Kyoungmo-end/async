package main

import (
	"fmt"
	"time"
)

func printNumber() {
	for i := 1; i <= 5; i++ {
		fmt.Println("숫자:", i)
		time.Sleep(500 * time.Millisecond)
	}
}

func printLetters() {
	for _, c := range []string{"A", "B", "C", "D", "E"} {
		fmt.Println("문자:", c)
		time.Sleep(700 * time.Millisecond)
	}
}

func main() {
	// 고루틴 실행
	go printNumber()
	go printLetters()

	// 메인 함수가 종료되지 않도록 대기
	time.Sleep(4 * time.Second)
	fmt.Println("메인 종료")
}
