package main

import "fmt"

// Component = Entry (shared Size step).
// Leaf = FileEntry (own size). Composite = Folder (sums children).
type Entry interface {
	// Component: the contract clients use for files and folders alike.
	Size() int
}

// FileEntry is the Leaf: a single item reporting its own size.
type FileEntry struct {
	Name string
	KB   int
}

func (f FileEntry) Size() int { return f.KB }

// Folder is the Composite: holds children and totals them recursively.
type Folder struct {
	Name     string
	Children []Entry
}

func (f Folder) Size() int {
	total := 0
	for _, child := range f.Children {
		total += child.Size()
	}
	return total
}

func main() {
	// Client builds the tree: root holds file-a plus docs/file-b.
	docs := Folder{Name: "docs", Children: []Entry{FileEntry{"file-b", 250}}}
	root := Folder{Name: "root", Children: []Entry{FileEntry{"file-a", 100}, docs}}
	// Client treats the whole tree through the one Size step.
	fmt.Println("[Composite] root contains file-a (100 KB) and docs/file-b (250 KB)")
	fmt.Printf("[Composite] Total size: %d KB\n", root.Size())
}
