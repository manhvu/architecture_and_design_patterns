// Component = Entry (shared size step).
// Leaf = FileEntry (own size). Composite = Folder (sums children).
abstract class Entry {
  // Component: the contract clients use for files and folders alike.
  int size();
}

class FileEntry implements Entry {
  // Leaf: a single item reporting its own size.
  final String name;
  final int bytes;
  FileEntry(this.name, this.bytes);
  @override
  int size() => bytes;
}

class Folder implements Entry {
  // Composite: holds child entries and totals them recursively.
  final String name;
  final List<Entry> children;
  Folder(this.name, this.children);
  @override
  int size() => children.fold(0, (sum, child) => sum + child.size());
}

void main() {
  // Client builds the tree: root holds file-a plus docs/file-b.
  final docs = Folder('docs', [FileEntry('file-b', 250)]);
  final root = Folder('root', [FileEntry('file-a', 100), docs]);
  // Client treats the whole tree through the one size step.
  print('[Composite] root contains file-a (100 KB) and docs/file-b (250 KB)');
  print('[Composite] Total size: ${root.size()} KB');
}
