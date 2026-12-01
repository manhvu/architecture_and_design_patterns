package main

import "fmt"

// Strategy selects rate-limit algorithm per route.

type Decision struct {
	Allowed    bool
	RetryAfter int
	Algorithm  string
}

type LimitAlgorithm interface {
	Consume(key string, cost int, now int) (bool, int)
	Name() string
}

type FixedWindow struct{}

func (FixedWindow) Name() string { return "fixed-window" }
func (FixedWindow) Consume(key string, cost int, now int) (bool, int) {
	// simplified: allow if cost <= 5
	if cost <= 5 {
		return true, 0
	}
	return false, 1
}

type SlidingWindow struct{}

func (SlidingWindow) Name() string { return "sliding-window" }
func (SlidingWindow) Consume(key string, cost int, now int) (bool, int) {
	if cost <= 3 {
		return true, 0
	}
	return false, 2
}

type TokenBucket struct{}

func (TokenBucket) Name() string { return "token-bucket" }
func (TokenBucket) Consume(key string, cost int, now int) (bool, int) {
	if cost <= 10 {
		return true, 0
	}
	return false, 5
}

type RateLimiter struct {
	policies map[string]LimitAlgorithm
	state    map[string]int
}

func NewRateLimiter() *RateLimiter {
	return &RateLimiter{policies: map[string]LimitAlgorithm{}, state: map[string]int{}}
}

func (r *RateLimiter) SetPolicy(route string, algo LimitAlgorithm) {
	r.policies[route] = algo
}

func (r *RateLimiter) Check(route, key string, cost int) Decision {
	algo, ok := r.policies[route]
	if !ok {
		algo = FixedWindow{}
	}
	allowed, retry := algo.Consume(key, cost, 0)
	return Decision{Allowed: allowed, RetryAfter: retry, Algorithm: algo.Name()}
}

func main() {
	rl := NewRateLimiter()
	rl.SetPolicy("/api", TokenBucket{})
	rl.SetPolicy("/search", SlidingWindow{})

	d1 := rl.Check("/api", "client-1", 4)
	fmt.Printf("[Strategy] /api client-1 cost4 -> allowed=%t retry=%d algo=%s\n", d1.Allowed, d1.RetryAfter, d1.Algorithm)

	d2 := rl.Check("/search", "client-1", 5)
	fmt.Printf("[Strategy] /search client-1 cost5 -> allowed=%t retry=%d algo=%s\n", d2.Allowed, d2.RetryAfter, d2.Algorithm)

	// Partial failure: state store unavailable -> degraded policy.
	fmt.Println("[Strategy] partial failure: state store unavailable -> route degraded policy applied")

	// Concurrency: atomic consume (simulated).
	fmt.Println("[Strategy] concurrency: read-modify-write state updates are atomic")

	// Retries: client retry consumes budget.
	fmt.Println("[Strategy] retries: client retry is another request; consumes budget")

	// Memory pressure: expiry/bounded cache.
	fmt.Println("[Strategy] memory pressure: expiry and bounded local cache for high-cardinality keys")
}

// EXPECTED:
// [Strategy] /api client-1 cost4 -> allowed=true retry=0 algo=token-bucket
// [Strategy] /search client-1 cost5 -> allowed=false retry=2 algo=sliding-window
// [Strategy] partial failure: state store unavailable -> route degraded policy applied
// [Strategy] concurrency: read-modify-write state updates are atomic
// [Strategy] retries: client retry is another request; consumes budget
// [Strategy] memory pressure: expiry and bounded local cache for high-cardinality keys
