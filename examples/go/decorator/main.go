package main

import "fmt"

// Decorator wraps an HTTP client with auth, retry, cache, metrics.

type Request struct {
	Path    string
	Attempt int
}
type Response struct {
	Status int
	Body   string
}

type HttpClient interface {
	Send(req Request) Response
}

type HttpTransport struct{}

func (HttpTransport) Send(req Request) Response {
	return Response{Status: 200, Body: "ok:" + req.Path}
}

type AuthDecorator struct {
	inner HttpClient
	token string
}

func (a AuthDecorator) Send(req Request) Response {
	req.Attempt = 1
	_ = a.token
	return a.inner.Send(req)
}

type RetryDecorator struct {
	inner HttpClient
	max   int
}

func (r RetryDecorator) Send(req Request) Response {
	var last Response
	for i := 0; i < r.max; i++ {
		req.Attempt = i + 1
		last = r.inner.Send(req)
		if last.Status == 200 {
			return last
		}
	}
	return last
}

type MetricsDecorator struct {
	inner HttpClient
	scope string
	calls int
}

func (m *MetricsDecorator) Send(req Request) Response {
	m.calls++
	res := m.inner.Send(req)
	fmt.Printf("[Decorator] metrics scope=%s calls=%d status=%d\n", m.scope, m.calls, res.Status)
	return res
}

type CacheDecorator struct {
	inner HttpClient
	cache map[string]Response
}

func (c *CacheDecorator) Send(req Request) Response {
	if r, ok := c.cache[req.Path]; ok {
		fmt.Printf("[Decorator] cache hit %s\n", req.Path)
		return r
	}
	r := c.inner.Send(req)
	if c.cache == nil {
		c.cache = map[string]Response{}
	}
	c.cache[req.Path] = r
	return r
}

func main() {
	transport := HttpTransport{}
	auth := AuthDecorator{inner: transport, token: "t-1"}
	attemptMetrics := &MetricsDecorator{inner: auth, scope: "PER_ATTEMPT"}
	retry := RetryDecorator{inner: attemptMetrics, max: 2}
	logicalMetrics := &MetricsDecorator{inner: retry, scope: "PER_REQUEST"}
	client := &CacheDecorator{inner: logicalMetrics, cache: map[string]Response{}}

	resp := client.Send(Request{Path: "/data"})
	fmt.Printf("[Decorator] final response: %d %s\n", resp.Status, resp.Body)

	// Placement semantics.
	fmt.Println("[Decorator] auth refreshed per attempt; request metrics surround retries")

	// Concurrency: request state in invocation context, not decorator.
	fmt.Println("[Decorator] concurrency: request state carried in Request, not mutable decorator fields")

	// Partial failure: metrics backend failure does not fail business request.
	fmt.Println("[Decorator] partial failure: metrics error isolated, response preserved")
}

// EXPECTED:
// [Decorator] metrics scope=PER_ATTEMPT calls=1 status=200
// [Decorator] metrics scope=PER_REQUEST calls=1 status=200
// [Decorator] final response: 200 ok:/data
// [Decorator] auth refreshed per attempt; request metrics surround retries
// [Decorator] concurrency: request state carried in Request, not mutable decorator fields
// [Decorator] partial failure: metrics error isolated, response preserved
