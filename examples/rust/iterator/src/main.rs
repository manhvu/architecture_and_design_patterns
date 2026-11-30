// Collection = Playlist (hides raw vec). Iterator = position tracker.
// Client = main loop, sees songs only through next().
struct Playlist {
    songs: Vec<String>,
}

impl Playlist {
    fn new() -> Self {
        Self {
            songs: vec!["Song A".into(), "Song B".into(), "Song C".into()],
        }
    }
    fn iterator(&self) -> PlaylistIterator<'_> {
        PlaylistIterator { songs: &self.songs, pos: 0 }
    }
}

struct PlaylistIterator<'a> {
    songs: &'a [String],
    pos: usize,
}

impl<'a> PlaylistIterator<'a> {
    fn next(&mut self) -> Option<&'a str> {
        let s = self.songs.get(self.pos)?;
        self.pos += 1;
        Some(s)
    }
}

fn main() {
    let playlist = Playlist::new();
    let mut it = playlist.iterator();
    while let Some(song) = it.next() {
        println!("[Iterator] Now playing: {song}");
    }
}
