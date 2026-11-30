package main

import "fmt"

// Subject = Photo (Display step). RealSubject = RealImage (costly load).
// Proxy controls RealImage: loads once on first display, caches afterwards.
type Photo interface {
	// Subject: the contract the gallery depends on.
	Display()
}

// RealImage is the RealSubject: the expensive file load plus display.
type RealImage struct{ Name string }

func LoadRealImage(name string) *RealImage {
	fmt.Printf("[Proxy] Loading %s from disk...\n", name)
	return &RealImage{Name: name}
}

func (r *RealImage) Display() {
	fmt.Printf("[Proxy] Displaying %s\n", r.Name)
}

// ImageProxy is the Proxy: same Display step, with a cached RealSubject.
type ImageProxy struct {
	Name string
	real *RealImage
}

func (p *ImageProxy) Display() {
	if p.real == nil {
		p.real = LoadRealImage(p.Name)
		p.real.Display()
		return
	}
	fmt.Printf("[Proxy] Displaying %s (from cache)\n", p.Name)
}

func main() {
	// Client (Gallery) displays through the Proxy contract twice.
	photo := &ImageProxy{Name: "photo.png"}
	photo.Display()
	photo.Display()
}
