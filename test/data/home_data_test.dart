import 'package:filmara/data/models/home/home_data.dart';
import 'package:filmara/data/models/home/home_section.dart';
import 'package:filmara/data/models/media/media.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('HomeData serializes and deserializes featured and sections cleanly', () {
    final original = HomeData(
      featured: [
        Media(
          postId: 637,
          title: 'Breaking Bad',
          url: 'https://www.f2mx.top/series/breaking-bad/',
          posterUrl: 'https://intocdn.top/poster.jpg',
          rating: '9.5',
          year: '2008',
          type: 'series',
          doubled: true,
          subtitle: true,
        ),
      ],
      sections: [
        HomeSection(
          title: 'سریال‌های به روز شده',
          items: [
            Media(
              postId: 4492,
              title: 'El Camino',
              url: 'https://www.f2mx.top/4492/breaking-bad-movie-2019/',
              type: 'movie',
            ),
          ],
        ),
      ],
    );

    final json = original.toJson();
    final roundTrip = HomeData.fromJson(json);

    expect(roundTrip.featured.length, 1);
    expect(roundTrip.featured.first.postId, 637);
    expect(roundTrip.featured.first.title, 'Breaking Bad');
    expect(roundTrip.sections.length, 1);
    expect(roundTrip.sections.first.items.first.postId, 4492);
  });
}
