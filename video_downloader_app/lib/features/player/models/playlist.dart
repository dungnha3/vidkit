class Playlist {
  final String id;
  final String name;
  final List<String> filePaths;

  Playlist({
    required this.id,
    required this.name,
    this.filePaths = const [],
  });

  Playlist copyWith({
    String? id,
    String? name,
    List<String>? filePaths,
  }) {
    return Playlist(
      id: id ?? this.id,
      name: name ?? this.name,
      filePaths: filePaths ?? this.filePaths,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'filePaths': filePaths,
    };
  }

  factory Playlist.fromJson(Map<String, dynamic> json) {
    return Playlist(
      id: json['id'] as String,
      name: json['name'] as String,
      filePaths: (json['filePaths'] as List<dynamic>?)?.map((e) => e as String).toList() ?? [],
    );
  }
}
