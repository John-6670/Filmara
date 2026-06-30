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
}