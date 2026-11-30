// Collection = Playlist (hides raw list). Iterator = PlaylistIterator.
// Client = main loop, sees songs only through first/next/done.
class Playlist {
  final List<String> _songs = const ['Song A', 'Song B', 'Song C'];
  PlaylistIterator iterator() => PlaylistIterator(_songs);
}

class PlaylistIterator {
  final List<String> _songs;
  int _pos = 0;
  PlaylistIterator(this._songs);
  bool get done => _pos >= _songs.length;
  String next() => _songs[_pos++];
}

void main() {
  final it = Playlist().iterator();
  while (!it.done) {
    print('[Iterator] Now playing: ${it.next()}');
  }
}
