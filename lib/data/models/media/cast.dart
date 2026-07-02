class Cast {
  final String name;
  final String? role;
  final String? imageUrl;

  Cast({
    required this.name,
    this.role,
    this.imageUrl
  });

  factory Cast.fromJson(Map<String, dynamic> json) {
    return Cast(
      name: json['name'],
      role: json['role'],
      imageUrl: json['imageUrl'],
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'role': role,
    'imageUrl': imageUrl,
  };
}