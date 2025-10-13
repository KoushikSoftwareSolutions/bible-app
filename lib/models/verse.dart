class Verse {
  final String id; // verseId or generated id
  final String reference; // canonical reference e.g. GEN 1:1 or Genesis 1:1
  final String text;

  Verse({required this.id, required this.reference, required this.text});

  Map<String, dynamic> toMap() =>
      {'id': id, 'reference': reference, 'text': text};

  factory Verse.fromMap(Map<String, dynamic> m) => Verse(
        id: m['id']?.toString() ?? '',
        reference: m['reference']?.toString() ?? '',
        text: m['text']?.toString() ?? '',
      );

  static List<Verse> parseFromContentNodes(List<dynamic> contentNodes,
      {String? bookName, String? chapterNumber}) {
    // Walk nodes similar to previous logic but produce Verse objects with canonical refs when possible
    final parsed = <Verse>[];
    String? currentRef;
    final buffer = StringBuffer();

    void pushCurrent() {
      if (currentRef != null) {
        final id = currentRef!;
        final refStr = (bookName != null && chapterNumber != null)
            ? '$bookName $chapterNumber:$currentRef'
            : currentRef!;
        parsed.add(
            Verse(id: id, reference: refStr, text: buffer.toString().trim()));
      }
      buffer.clear();
    }

    String? extractRefFromAttrs(dynamic attrs) {
      if (attrs == null) return null;
      if (attrs is Map) {
        if (attrs['number'] != null) return attrs['number'].toString();
        if (attrs['sid'] != null) return attrs['sid'].toString();
        if (attrs['verseId'] != null) return attrs['verseId'].toString();
      }
      return null;
    }

    void walk(dynamic node) {
      if (node == null) return;
      if (node is String) {
        if (currentRef == null) return;
        buffer.write(node);
        return;
      }
      if (node is Map) {
        final name = node['name'];
        final attrs = node['attrs'];
        if (name == 'verse') {
          final ref = extractRefFromAttrs(attrs) ??
              (node['items'] is List &&
                      node['items'].isNotEmpty &&
                      node['items'][0]['text'] != null
                  ? node['items'][0]['text'].toString()
                  : null);
          if (ref != null) {
            if (currentRef != null) pushCurrent();
            currentRef = ref.toString();
          }
          if (node['items'] is List) {
            for (final c in node['items']) {
              walk(c);
            }
          }
          return;
        }
        if (node['items'] is List) {
          for (final c in node['items']) {
            walk(c);
          }
          return;
        }
        if (node['text'] != null) {
          if (currentRef == null) return;
          buffer.write(node['text'].toString());
          buffer.write(' ');
          return;
        }
      }
    }

    for (final n in contentNodes) {
      walk(n);
    }
    if (currentRef != null) pushCurrent();
    return parsed;
  }
}
