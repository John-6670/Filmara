import 'package:html/parser.dart';
import 'package:flutter/foundation.dart';

import '../../data/models/media/media.dart';
import '../../data/models/home/home_section.dart';

class HomeScraper {
  List<Media> parseFeatured(String html) {
    final document = parse(html);

    final cards = document.querySelectorAll(
      '#suggested-thumbnails .splide__slide',
    );

    final otherDetails = document.querySelectorAll(
        '#suggested-movies .splide__slide'
    );


    final featured = <Media>[];

    for (int i = 0; i < cards.length; i++) {
      final card = cards[i];
      final detail = otherDetails[i];

      String title =
          detail.querySelector('h2')?.text.trim() ?? '';

      String? yearOfTitle;

      final splits = title.split(' ');
      if (splits.length > 1 && int.tryParse(splits[splits.length-1]) != null) {
        title = splits.sublist(0, splits.length - 1).join(' ');
        yearOfTitle = splits[splits.length-1];
      }

      final url =
          detail.querySelector('a')?.attributes['href'] ?? '';

      final image =
          card.querySelector('img')?.attributes['src'];

      final spans = detail.querySelectorAll('span');

      final year = spans.isNotEmpty
          ? spans[0].text.trim()
          : yearOfTitle;

      final rating = spans.length > 1
          ? spans[1].querySelector('strong')?.text.trim()
          : null;

      featured.add(
        Media(
          title: title,
          posterUrl: image,
          url: url,
          year: year,
          rating: rating,
          type: 'unknown',
        ),
      );
    }

    return featured;
  }

  List<HomeSection> parseSections(String html) {
    final document = parse(html);

    final sections = <HomeSection>[];

    // Example selectors only
    final sectionElements = document.querySelectorAll('#siteBody section');

    for (final section in sectionElements) {
      final title =
          section.querySelector('p')?.text.trim() ?? 'Unknown';

      final mediaItems = <Media>[];

      final cards = section.querySelectorAll('article');

      for (final card in cards) {
        String title = card.querySelector('h2')?.text.trim() ?? '';
        String? yearOfTitle;

        final splits = title.split(' ');
        if (splits.length > 1 && int.tryParse(splits[splits.length-1]) != null) {
          title = splits.sublist(0, splits.length - 1).join(' ');
          yearOfTitle = splits[splits.length-1];
        }

        final posterUrl =
          card.querySelector('.wp-post-image')?.attributes['data-splide-lazy'];

        final rating = card.querySelector('.entry-meta strong')?.text.trim();

        final yearText =
          card.querySelectorAll('.entry-meta span').last.text.trim();

        final year = yearOfTitle ?? ((yearText.isNotEmpty) ? yearText : null);

        final subtitle =
            card.querySelector(
                '.entry-icons i[title="زیرنویس چسبیده"]'
            ) != null;

        final doubled =
            card.querySelector(
                '.entry-icons i[title="دوبله فارسی"]'
            ) != null;

        mediaItems.add(
          Media(
            title: title,
            posterUrl: posterUrl,
            url: card.querySelector('.stretched-link')?.attributes['href'] ?? '',
            year: year,
            rating: rating,
            subtitle: subtitle,
            doubled: doubled
          ),
        );
      }

      sections.add(
        HomeSection(
          title: title,
          items: mediaItems,
        ),
      );
    }

    return sections;
  }
}