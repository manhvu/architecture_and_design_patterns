package main

import "fmt"

// Collection = Playlist (hides raw slice). Iterator tracks position.
// Client = main loop, sees songs only via Next/Done.
type Playlist struct{ songs []string }

func NewPlaylist() Playlist {
	return Playlist{songs: []string{"Song A", "Song B", "Song C"}}
}

func (p Playlist) Iterator() *PlaylistIterator {
	return &PlaylistIterator{songs: p.songs}
}

type PlaylistIterator struct {
	songs []string
	pos   int
}

func (it *PlaylistIterator) Done() bool { return it.pos >= len(it.songs) }
func (it *PlaylistIterator) Next() string {
	s := it.songs[it.pos]
	it.pos++
	return s
}

func main() {
	it := NewPlaylist().Iterator()
	for !it.Done() {
		fmt.Printf("[Iterator] Now playing: %s\n", it.Next())
	}
}
