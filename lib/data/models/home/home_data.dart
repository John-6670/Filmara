import 'home_section.dart';
import '../media/media.dart';

class HomeData {
  final List<Media> featured;
  final List<HomeSection> sections;

  HomeData({
    this.featured = const [],
    this.sections = const [],
  });

  factory HomeData.fromJson(Map<String, dynamic> json) {
    return HomeData(
      featured: (json['featured'] as List? ?? [])
          .map((e) => Media.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      sections: (json['sections'] as List? ?? [])
          .map((e) => HomeSection.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'featured': featured.map((e) => e.toJson()).toList(),
        'sections': sections.map((e) => e.toJson()).toList(),
      };
}
