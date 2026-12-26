import 'media.dart';

class PersonCredit {
  final Media media;
  final String? role;

  const PersonCredit({
    required this.media,
    this.role,
  });

  factory PersonCredit.fromJson(Map<String, dynamic> json) {
    return PersonCredit(
      media: Media.fromJson(Map<String, dynamic>.from(json['media'] as Map)),
      role: json['role'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'media': media.toJson(),
        'role': role,
      };
}

class PersonDetail {
  final String name;
  final String? englishName;
  final String url;
  final String? photoUrl;
  final List<String> facts;
  final String? bio;
  final List<PersonCredit> credits;

  const PersonDetail({
    required this.name,
    this.englishName,
    required this.url,
    this.photoUrl,
    this.facts = const [],
    this.bio,
    this.credits = const [],
  });

  factory PersonDetail.fromJson(Map<String, dynamic> json) {
    return PersonDetail(
      name: (json['name'] ?? '') as String,
      englishName: json['englishName'] as String?,
      url: (json['url'] ?? '') as String,
      photoUrl: json['photoUrl'] as String?,
      facts: List<String>.from(json['facts'] ?? const []),
      bio: json['bio'] as String?,
      credits: (json['credits'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => PersonCredit.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'englishName': englishName,
        'url': url,
        'photoUrl': photoUrl,
        'facts': facts,
        'bio': bio,
        'credits': credits.map((e) => e.toJson()).toList(),
      };
}
