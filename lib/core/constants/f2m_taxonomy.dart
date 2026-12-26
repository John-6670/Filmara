class F2mTerm {
  final String id;
  final String slug;
  final String labelFa;

  const F2mTerm({
    required this.id,
    required this.slug,
    required this.labelFa,
  });
}

/// Real WordPress genre term IDs extracted from `https://www.f2mx.top/?s=`.
const List<F2mTerm> f2mGenres = [
  F2mTerm(id: '49166', slug: 'action', labelFa: 'اکشن'),
  F2mTerm(id: '49160', slug: 'drama', labelFa: 'درام'),
  F2mTerm(id: '49159', slug: 'comedy', labelFa: 'کمدی'),
  F2mTerm(id: '49162', slug: 'sci-fi', labelFa: 'علمی تخیلی'),
  F2mTerm(
    id: '220319',
    slug: 'science-fiction',
    labelFa: 'علمی تخیلی (Science Fiction)',
  ),
  F2mTerm(id: '49161', slug: 'mystery', labelFa: 'معمایی'),
  F2mTerm(id: '49179', slug: 'crime', labelFa: 'جنایی'),
  F2mTerm(id: '49165', slug: 'thriller', labelFa: 'هیجان‌انگیز'),
  F2mTerm(id: '49174', slug: 'horror', labelFa: 'ترسناک'),
  F2mTerm(id: '49182', slug: 'fantasy', labelFa: 'فانتزی'),
  F2mTerm(id: '49170', slug: 'adventure', labelFa: 'ماجراجویی'),
  F2mTerm(id: '49173', slug: 'animation', labelFa: 'انیمیشن'),
  F2mTerm(id: '220320', slug: 'anime', labelFa: 'انیمه'),
  F2mTerm(id: '49167', slug: 'romance', labelFa: 'عاشقانه'),
  F2mTerm(id: '49342', slug: 'documentary', labelFa: 'مستند'),
  F2mTerm(id: '49181', slug: 'history', labelFa: 'تاریخی'),
  F2mTerm(id: '49190', slug: 'biography', labelFa: 'بیوگرافی'),
  F2mTerm(id: '49176', slug: 'war', labelFa: 'جنگی'),
  F2mTerm(id: '49199', slug: 'family', labelFa: 'خانوادگی'),
  F2mTerm(id: '49215', slug: 'western', labelFa: 'وسترن'),
  F2mTerm(id: '49183', slug: 'sport', labelFa: 'ورزشی'),
  F2mTerm(id: '221596', slug: 'sports', labelFa: 'ورزشی (Sports)'),
  F2mTerm(id: '49237', slug: 'musical', labelFa: 'موزیکال'),
  F2mTerm(id: '49243', slug: 'music', labelFa: 'موزیک'),
  F2mTerm(id: '49238', slug: 'short', labelFa: 'کوتاه'),
  F2mTerm(id: '49240', slug: 'talk-show', labelFa: 'تاک شو'),
  F2mTerm(id: '49336', slug: 'film-noir', labelFa: 'فیلم نوآر'),
  F2mTerm(id: '49343', slug: 'tv-show', labelFa: 'برنامه تلویزیونی'),
  F2mTerm(id: '49456', slug: 'game-show', labelFa: 'مسابقه'),
  F2mTerm(id: '49482', slug: 'melodrama', labelFa: 'ملودرام'),
  F2mTerm(id: '220441', slug: 'supernatural', labelFa: 'فراطبیعی'),
  F2mTerm(id: '220513', slug: 'medical', labelFa: 'پزشکی'),
  F2mTerm(id: '220525', slug: 'spy', labelFa: 'جاسوسی'),
  F2mTerm(id: '220881', slug: 'legal', labelFa: 'حقوقی'),
  F2mTerm(id: '220947', slug: 'nature', labelFa: 'طبیعت'),
  F2mTerm(id: '221019', slug: 'kids', labelFa: 'کودک و نوجوان'),
  F2mTerm(id: '223786', slug: 'travel', labelFa: 'سفر'),
];

/// Real WordPress country term IDs extracted from `https://www.f2mx.top/?s=`.
const List<F2mTerm> f2mCountries = [
  F2mTerm(id: '74924', slug: 'united-states', labelFa: 'آمریکا'),
  F2mTerm(id: '74923', slug: 'united-kingdom', labelFa: 'انگلیس'),
  F2mTerm(id: '74938', slug: 'south-korea', labelFa: 'کره جنوبی'),
  F2mTerm(id: '74928', slug: 'japan', labelFa: 'ژاپن'),
  F2mTerm(id: '74926', slug: 'france', labelFa: 'فرانسه'),
  F2mTerm(id: '74933', slug: 'germany', labelFa: 'آلمان'),
  F2mTerm(id: '74931', slug: 'spain', labelFa: 'اسپانیا'),
  F2mTerm(id: '74951', slug: 'italy', labelFa: 'ایتالیا'),
  F2mTerm(id: '74929', slug: 'canada', labelFa: 'کانادا'),
  F2mTerm(id: '74922', slug: 'india', labelFa: 'هند'),
  F2mTerm(id: '74925', slug: 'turkey', labelFa: 'ترکیه'),
  F2mTerm(id: '74959', slug: 'iran', labelFa: 'ایران'),
  F2mTerm(id: '74935', slug: 'china', labelFa: 'چین'),
  F2mTerm(id: '74947', slug: 'australia', labelFa: 'استرالیا'),
  F2mTerm(id: '74941', slug: 'sweden', labelFa: 'سوئد'),
  F2mTerm(id: '74950', slug: 'russia', labelFa: 'روسیه'),
  F2mTerm(id: '74943', slug: 'denmark', labelFa: 'دانمارک'),
  F2mTerm(id: '74936', slug: 'norway', labelFa: 'نروژ'),
  F2mTerm(id: '74940', slug: 'netherlands', labelFa: 'هلند'),
  F2mTerm(id: '74942', slug: 'poland', labelFa: 'لهستان'),
  F2mTerm(id: '74927', slug: 'belgium', labelFa: 'بلژیک'),
  F2mTerm(id: '74948', slug: 'ireland', labelFa: 'ایرلند'),
  F2mTerm(id: '74957', slug: 'hong-kong', labelFa: 'هنگ کنگ'),
  F2mTerm(id: '74958', slug: 'taiwan', labelFa: 'تایوان'),
  F2mTerm(id: '74968', slug: 'mexico', labelFa: 'مکزیک'),
  F2mTerm(id: '74967', slug: 'brazil', labelFa: 'برزیل'),
  F2mTerm(id: '74930', slug: 'argentina', labelFa: 'آرژانتین'),
  F2mTerm(id: '74970', slug: 'thailand', labelFa: 'تایلند'),
];

const Map<String, String> _genreAliases = {
  'reality-tv': '49343',
  'children': '221019',
  'sci-fi-fantasy': '49162',
};

const Map<String, String> _countryAliases = {
  'usa': '74924',
  'us': '74924',
  'uk': '74923',
  'korea': '74938',
};

final _digitsOnly = RegExp(r'^\d+$');

String _normalizeTerm(String raw) {
  return raw.trim().toLowerCase().replaceAll(RegExp(r'[\s_]+'), '-');
}

String? resolveGenreId(String? input) {
  if (input == null) return null;
  final trimmed = input.trim();
  if (trimmed.isEmpty) return null;
  if (_digitsOnly.hasMatch(trimmed)) return trimmed;

  final normalized = _normalizeTerm(trimmed);
  for (final term in f2mGenres) {
    if (term.slug == normalized || term.labelFa == trimmed) {
      return term.id;
    }
  }
  return _genreAliases[normalized];
}

String? resolveCountryId(String? input) {
  if (input == null) return null;
  final trimmed = input.trim();
  if (trimmed.isEmpty) return null;
  if (_digitsOnly.hasMatch(trimmed)) return trimmed;

  final normalized = _normalizeTerm(trimmed);
  for (final term in f2mCountries) {
    if (term.slug == normalized || term.labelFa == trimmed) {
      return term.id;
    }
  }
  return _countryAliases[normalized];
}

String genreLabelFa(String? value) {
  if (value == null || value.trim().isEmpty) return 'ژانر';
  final trimmed = value.trim();
  final normalized = _normalizeTerm(trimmed);
  for (final term in f2mGenres) {
    if (term.id == trimmed || term.slug == normalized) {
      return term.labelFa;
    }
  }
  return trimmed;
}

String countryLabelFa(String? value) {
  if (value == null || value.trim().isEmpty) return 'کشور سازنده';
  final trimmed = value.trim();
  final normalized = _normalizeTerm(trimmed);
  for (final term in f2mCountries) {
    if (term.id == trimmed || term.slug == normalized) {
      return term.labelFa;
    }
  }
  return trimmed;
}
