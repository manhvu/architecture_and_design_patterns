package main

import "fmt"

// Flyweight = FontStyle record shared across glyphs.
// Factory = StyleFactory caches one record per style name.
// Context = lightweight Glyph (position + style reference).
type FontStyle struct {
	// Flyweight: the shared, heavy, reusable state.
	Name string
	Data string
}

// StyleFactory is the Factory: same record for repeat style requests.
type StyleFactory struct {
	cache map[string]*FontStyle
}

func (f *StyleFactory) Style(name string) *FontStyle {
	if f.cache == nil {
		f.cache = map[string]*FontStyle{}
	}
	if s, ok := f.cache[name]; ok {
		return s
	}
	s := &FontStyle{Name: name, Data: name + "-font-data"}
	f.cache[name] = s
	return s
}

func (f *StyleFactory) SharedCount() int { return len(f.cache) }

// Glyph is the Context: tiny per-item data plus a shared Flyweight.
type Glyph struct {
	Pos   int
	Style *FontStyle
}

func main() {
	// Client renders 1000 glyphs through the factory: only 2 shared records.
	factory := &StyleFactory{}
	glyphs := make([]Glyph, 0, 1000)
	for i := 1; i <= 1000; i++ {
		name := "italic"
		if i%2 == 0 {
			name = "bold"
		}
		glyphs = append(glyphs, Glyph{Pos: i, Style: factory.Style(name)})
	}
	total := len(glyphs)
	shared := factory.SharedCount()
	fmt.Printf("[Flyweight] Total glyphs: %d, shared styles: %d\n", total, shared)
	fmt.Printf("[Flyweight] Reused font data %d times\n", total-shared)
}
