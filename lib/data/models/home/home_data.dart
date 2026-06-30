import 'home_section.dart';
import '../media/media.dart';

class HomeData {
  final List<Media> featured;
  final List<HomeSection> sections;

  HomeData({
    this.featured = const [],
    this.sections = const [],
  });
}