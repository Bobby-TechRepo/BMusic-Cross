/// FNV-1a 64-bit hash: short, and stable across launches and platforms.
int fnv1a(String text) {
  var hash = -0x340d631b7bdddcdb; // 0xcbf29ce484222325
  for (final unit in text.codeUnits) {
    hash ^= unit;
    hash *= 0x100000001b3;
  }
  return hash;
}

/// A positive, never-zero ID for songs, albums and artists that have no MediaStore ID.
int stableId(String text) {
  final id = fnv1a(text) & 0x7fffffffffffffff;
  return id == 0 ? 1 : id;
}
