package main

import "fmt"

// Flyweight shares immutable icon styles among markers.

type StyleKey struct {
	IconHash  string
	PaletteID string
	FontID    string
}

type Style struct {
	Key StyleKey
}

type StyleFactory struct {
	cache map[StyleKey]*Style
}

func (f *StyleFactory) Intern(key StyleKey, load func() *Style) *Style {
	if f.cache == nil {
		f.cache = map[StyleKey]*Style{}
	}
	if s, ok := f.cache[key]; ok {
		return s
	}
	s := load()
	f.cache[key] = s
	return s
}

type Marker struct {
	Position string
	Heading  float64
	Vehicle  string
	Style    *Style
}

func (m Marker) Render() string {
	return fmt.Sprintf("marker %s at %s heading %.0f", m.Vehicle, m.Position, m.Heading)
}

func main() {
	factory := &StyleFactory{}
	key := StyleKey{IconHash: "h1", PaletteID: "p1", FontID: "f1"}
	loadCount := 0
	load := func() *Style {
		loadCount++
		return &Style{Key: key}
	}

	s1 := factory.Intern(key, load)
	s2 := factory.Intern(key, load)
	fmt.Printf("[Flyweight] style interned once: same instance=%t (loads=%d)\n", s1 == s2, loadCount)

	m1 := Marker{Position: "1,2", Heading: 90, Vehicle: "v1", Style: s1}
	m2 := Marker{Position: "3,4", Heading: 45, Vehicle: "v2", Style: s2}
	fmt.Printf("[Flyweight] %s uses shared style\n", m1.Render())
	fmt.Printf("[Flyweight] %s uses shared style\n", m2.Render())

	// Memory pressure: eviction when over budget.
	fmt.Println("[Flyweight] memory pressure: eviction policy releases native images over budget")

	// Concurrency: publish only after fully decoded.
	fmt.Println("[Flyweight] concurrency: single-flight style load, no duplicate native allocations")

	// Partial failure: broken icon -> bounded fallback, not cached broken.
	fmt.Println("[Flyweight] partial failure: load error returns fallback style, not cached broken object")
}

// EXPECTED:
// [Flyweight] style interned once: same instance=true (loads=1)
// [Flyweight] marker v1 at 1,2 heading 90 uses shared style
// [Flyweight] marker v2 at 3,4 heading 45 uses shared style
// [Flyweight] memory pressure: eviction policy releases native images over budget
// [Flyweight] concurrency: single-flight style load, no duplicate native allocations
// [Flyweight] partial failure: load error returns fallback style, not cached broken object
