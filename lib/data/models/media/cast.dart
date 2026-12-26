class Cast {
  final String name;
  final String? role;
  final String? imageUrl;
  final String? url;

  Cast({
    required this.name,
    this.role,
    this.imageUrl,
    this.url,
  });

  String? get slug {
    final raw = url;
    if (raw == null || raw.isEmpty) return null;
    final match = RegExp(r'/person/([^/]+)/?').firstMatch(raw);
    return match?.group(1);
  }

  factory Cast.fromJson(Map<String, dynamic> json) {
    return Cast(
      name: json['name'],
      role: json['role'],
      imageUrl: json['imageUrl'],
      url: json['url'],
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'role': role,
        'imageUrl': imageUrl,
        'url': url,
      };
}
