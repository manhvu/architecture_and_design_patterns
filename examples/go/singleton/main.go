package main

import (
	"fmt"
	"sync"
)

// Singleton: one AuditLog guarded by sync.Once.
// Get Instance = GetAuditLog; The One Instance = instance var.
type AuditLog struct {
	writes int
}

var (
	instance *AuditLog
	once     sync.Once
)

func GetAuditLog() *AuditLog {
	once.Do(func() { instance = &AuditLog{} })
	return instance
}

func (a *AuditLog) Write(_ string) { a.writes++ }

func main() {
	a := GetAuditLog()
	b := GetAuditLog()
	a.Write("boot")
	b.Write("ready")
	fmt.Printf("[Singleton] same instance: %v (%p)\n", a == b, a)
	fmt.Printf("[Singleton] write count: %d\n", a.writes)
}
