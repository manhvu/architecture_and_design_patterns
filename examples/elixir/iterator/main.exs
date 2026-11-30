# Collection = Playlist (hides raw list). Iterator = Stream walk.
# Client = player loop below, sees songs only via the iterator.
defmodule Playlist do
  # Collection: owns songs, hands out an iterator (a stream).
  def songs, do: ["Song A", "Song B", "Song C"]
  def iterator, do: Stream.map(songs(), & &1)
end

Enum.each(Playlist.iterator(), fn song ->
  IO.puts("[Iterator] Now playing: #{song}")
end)
