import '../media/media.dart';

class HomeSection {
  final String title;
  final String? seeAllUrl;
  final List<Media> items;

  HomeSection({
    required this.title,
    this.seeAllUrl,
    required this.items,
  });

  factory HomeSection.fromJson(Map<String, dynamic> json) {
    return HomeSection(
        title: json['title'],
        seeAllUrl: json['seeAllUrl'],
        items: (json['items'] as List? ?? [])
            .map((e) => Media.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'title': title,
    'seeAllUrl': seeAllUrl,
    'items': items.map((e) => e.toJson()).toList()
  };
}