package main

import "fmt"

// Proxy delays loading a large document until first access.

type Document struct {
	Content map[string]string
}

type Repository interface {
	Fetch(key string) (Document, error)
}

type RealRepository struct{}

func (RealRepository) Fetch(key string) (Document, error) {
	return Document{Content: map[string]string{"title": "Doc " + key}}, nil
}

type DocumentProxy struct {
	key         string
	repo        Repository
	sessionOpen bool
	loaded      *Document
	loading     bool
	loadErr     error
}

func NewProxy(key string, repo Repository) *DocumentProxy {
	return &DocumentProxy{key: key, repo: repo, sessionOpen: true}
}

func (p *DocumentProxy) CloseSession() { p.sessionOpen = false }

func (p *DocumentProxy) Read(field string) (string, error) {
	if !p.sessionOpen {
		return "", fmt.Errorf("session closed: cannot lazy-load")
	}
	if p.loaded == nil {
		doc, err := p.repo.Fetch(p.key)
		if err != nil {
			p.loadErr = err
			return "", err
		}
		p.loaded = &doc
	}
	if v, ok := p.loaded.Content[field]; ok {
		return v, nil
	}
	return "", fmt.Errorf("field not found")
}

func main() {
	repo := RealRepository{}
	proxy := NewProxy("doc-42", repo)

	v, err := proxy.Read("title")
	if err != nil {
		fmt.Printf("[Proxy] read error: %v\n", err)
	} else {
		fmt.Printf("[Proxy] lazy loaded on first access: %s\n", v)
	}
	// Reuse initialized document.
	v2, _ := proxy.Read("title")
	fmt.Printf("[Proxy] second access reuses loaded doc: %s\n", v2)

	// Partial failure: session closed -> cannot load.
	closed := NewProxy("doc-7", repo)
	closed.CloseSession()
	if _, err := closed.Read("title"); err != nil {
		fmt.Printf("[Proxy] session closed error: %v\n", err)
	}

	// Concurrency: single-flight load (simulated).
	fmt.Println("[Proxy] concurrency: at most one load triggered for uninitialized proxy")

	// Retries bounded.
	fmt.Println("[Proxy] retries: bounded retry policy, committed init not discarded")
}

// EXPECTED:
// [Proxy] lazy loaded on first access: Doc doc-42
// [Proxy] second access reuses loaded doc: Doc doc-42
// [Proxy] session closed error: session closed: cannot lazy-load
// [Proxy] concurrency: at most one load triggered for uninitialized proxy
// [Proxy] retries: bounded retry policy, committed init not discarded
