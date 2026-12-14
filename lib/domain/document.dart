class Document {
  const Document({
    this.id,
    required this.name,
    required this.file,
    required this.thumb,
    required this.pages,
    required this.size,
    required this.created,
    this.favorite = false,
    this.deleted = false,
    this.text = '',
  });

  final int? id;
  final String name;

  /// File names inside the documents directory (not absolute paths,
  /// because the iOS container path changes between updates).
  final String file;
  final String thumb;
  final int pages;
  final int size;
  final DateTime created;
  final bool favorite;
  final bool deleted;

  /// Recognised text, used for content search.
  final String text;

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'file': file,
        'thumb': thumb,
        'pages': pages,
        'size': size,
        'created': created.millisecondsSinceEpoch,
        'favorite': favorite ? 1 : 0,
        'deleted': deleted ? 1 : 0,
        'text': text,
      };

  factory Document.fromMap(Map<String, Object?> m) => Document(
        id: m['id'] as int?,
        name: m['name'] as String,
        file: m['file'] as String,
        thumb: m['thumb'] as String,
        pages: m['pages'] as int,
        size: m['size'] as int,
        created: DateTime.fromMillisecondsSinceEpoch(m['created'] as int),
        favorite: m['favorite'] == 1,
        deleted: m['deleted'] == 1,
        text: m['text'] as String? ?? '',
      );

  Document copyWith(
          {String? name, bool? favorite, bool? deleted, String? text}) => Document(
        id: id,
        name: name ?? this.name,
        file: file,
        thumb: thumb,
        pages: pages,
        size: size,
        created: created,
        favorite: favorite ?? this.favorite,
        deleted: deleted ?? this.deleted,
        text: text ?? this.text,
      );
}
